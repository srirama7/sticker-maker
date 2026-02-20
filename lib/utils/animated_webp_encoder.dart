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
    for (final frame in frames) {
      frameDataList.add(_extractBitstream(frame.webpBytes));
    }

    // Build the content (everything after 'RIFF' + size + 'WEBP')
    final contentBuilder = BytesBuilder();

    // VP8X chunk — animation flag + alpha flag
    contentBuilder.add(_buildVP8XChunk(
      canvasWidth: canvasWidth,
      canvasHeight: canvasHeight,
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

  /// Strips the 12-byte RIFF+WEBP header from a static WebP file.
  /// If the file has a VP8X chunk, it is also stripped (ANMF frame data
  /// should contain only image chunks: VP8, VP8L, or ALPH+VP8).
  static Uint8List _extractBitstream(Uint8List webpBytes) {
    if (webpBytes.length < 12) {
      throw ArgumentError('Invalid WebP file: too short');
    }

    final riff = String.fromCharCodes(webpBytes.sublist(0, 4));
    final webp = String.fromCharCodes(webpBytes.sublist(8, 12));

    if (riff != 'RIFF' || webp != 'WEBP') {
      throw ArgumentError('Invalid WebP file: missing RIFF/WEBP header');
    }

    // Check if the first chunk after header is VP8X (extended format)
    if (webpBytes.length >= 20) {
      final firstChunk = String.fromCharCodes(webpBytes.sublist(12, 16));
      if (firstChunk == 'VP8X') {
        // Skip the VP8X chunk — keep only the image data chunks (ALPH, VP8, VP8L)
        final vp8xDataSize = _readUint32LE(webpBytes, 16);
        var afterVP8X = 20 + vp8xDataSize;
        if (vp8xDataSize.isOdd) afterVP8X++; // RIFF padding
        if (afterVP8X < webpBytes.length) {
          return Uint8List.sublistView(webpBytes, afterVP8X);
        }
      }
    }

    // Simple WebP (VP8 or VP8L only) — return everything after the 12-byte header
    return Uint8List.sublistView(webpBytes, 12);
  }

  static Uint8List _buildVP8XChunk({
    required int canvasWidth,
    required int canvasHeight,
  }) {
    final builder = BytesBuilder();
    builder.add(_ascii('VP8X'));
    builder.add(_uint32LE(10)); // chunk data size

    // Flags byte: bit 1 = Animation, bit 4 = Alpha
    builder.addByte(0x12);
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
    // Flags: bit 0 = dispose to background, bit 1 = blending (0 = alpha blend)
    builder.addByte(0x01);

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
