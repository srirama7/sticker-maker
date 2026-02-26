import 'dart:typed_data';

/// A single frame to be included in an animated WebP.
class WebPFrame {
  final Uint8List webpBytes;
  final int durationMs;

  const WebPFrame({required this.webpBytes, required this.durationMs});
}

/// Encodes a list of static WebP frames into a single animated WebP file
/// using the RIFF container format (VP8X + ANIM + ANMF chunks).
class AnimatedWebPEncoder {
  /// Encodes [frames] into an animated WebP.
  ///
  /// Each frame's [WebPFrame.webpBytes] must be a complete static WebP file.
  /// The encoder strips the RIFF header and embeds the bitstream in ANMF chunks.
  static Uint8List encode(
    List<WebPFrame> frames, {
    int loopCount = 0,
    int canvasWidth = 512,
    int canvasHeight = 512,
  }) {
    if (frames.isEmpty) {
      throw ArgumentError('At least one frame is required');
    }

    // Extract frame bitstreams (strip RIFF+WEBP header from each static WebP)
    final frameDataList = <Uint8List>[];
    var hasAlpha = false;
    for (final frame in frames) {
      final extracted = _extractBitstream(frame.webpBytes);
      frameDataList.add(extracted.data);
      if (extracted.hasAlpha) hasAlpha = true;
    }

    // Build the content (everything after 'RIFF' + size + 'WEBP')
    final contentBuilder = BytesBuilder();

    // VP8X chunk — animation flag + alpha flag (set dynamically)
    contentBuilder.add(_buildVP8XChunk(
      canvasWidth: canvasWidth,
      canvasHeight: canvasHeight,
      hasAlpha: hasAlpha,
    ));

    // ANIM chunk — background color + loop count
    contentBuilder.add(_buildANIMChunk(loopCount: loopCount));

    // ANMF chunk per frame
    for (int i = 0; i < frames.length; i++) {
      contentBuilder.add(_buildANMFChunk(
        frameData: frameDataList[i],
        durationMs: frames[i].durationMs,
        canvasWidth: canvasWidth,
        canvasHeight: canvasHeight,
      ));
    }

    final content = contentBuilder.toBytes();

    // Wrap in RIFF container
    final builder = BytesBuilder();
    builder.add(_ascii('RIFF'));
    builder.add(_uint32LE(content.length + 4)); // +4 for 'WEBP'
    builder.add(_ascii('WEBP'));
    builder.add(content);

    return builder.toBytes() as Uint8List;
  }

  /// Extracts frame-valid chunks (ALPH + VP8 or VP8L) from a static WebP file.
  /// Properly parses all RIFF chunks and skips VP8X, ICCP, EXIF, XMP etc.
  /// that are NOT valid inside ANMF frame data.
  ///
  /// Returns a record of (frameData, hasAlpha).
  static ({Uint8List data, bool hasAlpha}) _extractBitstream(Uint8List webpBytes) {
    if (webpBytes.length < 12) {
      throw ArgumentError('Invalid WebP file: too short');
    }

    final riff = String.fromCharCodes(webpBytes.sublist(0, 4));
    final webp = String.fromCharCodes(webpBytes.sublist(8, 12));

    if (riff != 'RIFF' || webp != 'WEBP') {
      throw ArgumentError('Invalid WebP file: missing RIFF/WEBP header');
    }

    // Parse all RIFF chunks, keeping only frame-valid ones
    var offset = 12;
    final builder = BytesBuilder();
    var hasAlpha = false;

    while (offset + 8 <= webpBytes.length) {
      final fourcc = String.fromCharCodes(webpBytes.sublist(offset, offset + 4));
      final chunkDataSize = _readUint32LE(webpBytes, offset + 4);
      final paddedSize = chunkDataSize + (chunkDataSize.isOdd ? 1 : 0);
      final chunkTotal = 8 + paddedSize;

      switch (fourcc) {
        case 'VP8 ': // Lossy bitstream - valid inside ANMF
          final end = (offset + chunkTotal).clamp(0, webpBytes.length);
          builder.add(webpBytes.sublist(offset, end));
        case 'VP8L': // Lossless bitstream (always has alpha) - valid inside ANMF
          hasAlpha = true;
          final end = (offset + chunkTotal).clamp(0, webpBytes.length);
          builder.add(webpBytes.sublist(offset, end));
        case 'ALPH': // Alpha data for lossy frames - valid inside ANMF
          hasAlpha = true;
          final end = (offset + chunkTotal).clamp(0, webpBytes.length);
          builder.add(webpBytes.sublist(offset, end));
        // Skip VP8X, ICCP, EXIF, XMP and other non-frame chunks
      }

      offset += chunkTotal;
    }

    final result = builder.toBytes();
    if (result.isEmpty) {
      throw ArgumentError('Invalid WebP file: no VP8/VP8L bitstream found');
    }
    return (data: result as Uint8List, hasAlpha: hasAlpha);
  }

  static Uint8List _buildVP8XChunk({
    required int canvasWidth,
    required int canvasHeight,
    bool hasAlpha = true,
  }) {
    final builder = BytesBuilder();
    builder.add(_ascii('VP8X'));
    builder.add(_uint32LE(10)); // chunk data size

    // Flags byte: bit 1 = Animation, bit 4 = Alpha (set dynamically)
    var flags = 0x02; // Animation flag always set
    if (hasAlpha) flags |= 0x10; // Alpha flag
    builder.addByte(flags);
    // 3 reserved bytes
    builder.add([0, 0, 0]);

    // Canvas width minus one (24-bit LE)
    builder.add(_uint24LE(canvasWidth - 1));
    // Canvas height minus one (24-bit LE)
    builder.add(_uint24LE(canvasHeight - 1));

    return builder.toBytes() as Uint8List;
  }

  static Uint8List _buildANIMChunk({int loopCount = 0}) {
    final builder = BytesBuilder();
    builder.add(_ascii('ANIM'));
    builder.add(_uint32LE(6)); // chunk data size

    // Background color (BGRA) — transparent black
    builder.add([0, 0, 0, 0]);
    // Loop count (16-bit LE, 0 = infinite)
    builder.add(_uint16LE(loopCount));

    return builder.toBytes() as Uint8List;
  }

  static Uint8List _buildANMFChunk({
    required Uint8List frameData,
    required int durationMs,
    required int canvasWidth,
    required int canvasHeight,
  }) {
    // ANMF payload: 16-byte header + frame bitstream
    final payloadSize = 16 + frameData.length;

    final builder = BytesBuilder();
    builder.add(_ascii('ANMF'));
    builder.add(_uint32LE(payloadSize));

    // Frame X offset / 2 (24-bit LE) — 0
    builder.add(_uint24LE(0));
    // Frame Y offset / 2 (24-bit LE) — 0
    builder.add(_uint24LE(0));
    // Frame width minus one (24-bit LE)
    builder.add(_uint24LE(canvasWidth - 1));
    // Frame height minus one (24-bit LE)
    builder.add(_uint24LE(canvasHeight - 1));
    // Frame duration in ms (24-bit LE)
    builder.add(_uint24LE(durationMs));
    // Flags: bit 1 = no blending (overwrite), ensures each frame fully replaces
    builder.addByte(0x02);

    // Frame bitstream data
    builder.add(frameData);

    // RIFF padding byte if payload size is odd
    if (payloadSize.isOdd) {
      builder.addByte(0);
    }

    return builder.toBytes() as Uint8List;
  }

  // --- Binary helpers ---

  static List<int> _ascii(String s) => s.codeUnits;

  static List<int> _uint32LE(int value) => [
        value & 0xFF,
        (value >> 8) & 0xFF,
        (value >> 16) & 0xFF,
        (value >> 24) & 0xFF,
      ];

  static List<int> _uint24LE(int value) => [
        value & 0xFF,
        (value >> 8) & 0xFF,
        (value >> 16) & 0xFF,
      ];

  static List<int> _uint16LE(int value) => [
        value & 0xFF,
        (value >> 8) & 0xFF,
      ];

  static int _readUint32LE(Uint8List data, int offset) =>
      data[offset] |
      (data[offset + 1] << 8) |
      (data[offset + 2] << 16) |
      (data[offset + 3] << 24);
}
