import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

import '../domain/claims.dart';

/// Secure claim-reference QR payload builder.
///
/// CRITICAL SECURITY REQUIREMENT:
/// Never place readable patient details (name, DOB, diagnosis, medicines, folder number)
/// in the QR payload. The payload must only resolve to an authorized, opaque claim
/// verification endpoint with a cryptographic authentication token.
abstract final class NhisClaimQrPayload {
  static const String _secretSalt = 'HEALTHOS_NHIS_AUTH_VERIFY_2026';

  /// Generates the secure, non-PHI verification URL.
  static String buildPayload(NhisClaimDraft claim) {
    final claimRef = claim.id;
    final hiCode = claim.facilityCode ?? 'HC-01';
    final visitDateStr = claim.visitDate.toIso8601String().split('T').first;

    // Cryptographic HMAC/hash token over opaque references only
    final rawToHash = '$claimRef:$hiCode:$visitDateStr:$_secretSalt';
    final token = sha256.convert(utf8.encode(rawToHash)).toString().substring(0, 16);

    return 'https://claims.nhis.gov.gh/verify?claimRef=${Uri.encodeComponent(claimRef)}&hiCode=${Uri.encodeComponent(hiCode)}&auth=$token';
  }

  /// Verifies that a given payload contains no readable patient identifiers.
  static bool verifyNoReadablePhi(String payload, NhisClaimDraft claim) {
    final checks = [
      claim.patientFullName,
      claim.nhisNumber,
      if (claim.folderNumber != null && claim.folderNumber!.isNotEmpty) claim.folderNumber!,
      claim.primaryDiagnosisName,
      ...claim.items.map((i) => i.description),
    ];
    for (final term in checks) {
      if (term.trim().length >= 3 && payload.toLowerCase().contains(term.toLowerCase())) {
        return false;
      }
    }
    return true;
  }
}

/// Standalone, dependency-free QR Code Encoder (Version 4, 33x33 matrix, Byte Mode, Level L ECC).
/// Produces a deterministic module matrix and SVG markup without external packages.
class NhisQrEncoder {
  static final List<int> _expTable = List.filled(512, 0);
  static final List<int> _logTable = List.filled(256, 0);
  static bool _tablesInitialized = false;

  static void _initGf() {
    if (_tablesInitialized) return;
    var val = 1;
    for (var i = 0; i < 255; i++) {
      _expTable[i] = val;
      _expTable[i + 255] = val;
      _logTable[val] = i;
      val <<= 1;
      if (val >= 256) val ^= 0x11D;
    }
    _tablesInitialized = true;
  }

  static int _gfMul(int a, int b) {
    if (a == 0 || b == 0) return 0;
    return _expTable[_logTable[a] + _logTable[b]];
  }

  static List<int> _generateEcPoly(int count) {
    var poly = <int>[1];
    for (var i = 0; i < count; i++) {
      final factor = [1, _expTable[i]];
      final next = List.filled(poly.length + 1, 0);
      for (var j = 0; j < poly.length; j++) {
        next[j] ^= _gfMul(poly[j], factor[0]);
        next[j + 1] ^= _gfMul(poly[j], factor[1]);
      }
      poly = next;
    }
    return poly;
  }

  static List<int> _calculateEcCodewords(List<int> data, int ecCount) {
    final genPoly = _generateEcPoly(ecCount);
    final remainder = List<int>.from(data)..addAll(List.filled(ecCount, 0));
    for (var i = 0; i < data.length; i++) {
      final factor = remainder[i];
      if (factor != 0) {
        for (var j = 0; j < genPoly.length; j++) {
          remainder[i + j] ^= _gfMul(genPoly[j], factor);
        }
      }
    }
    return remainder.sublist(data.length);
  }

  /// Encodes [text] into a 33x33 QR matrix (Version 4, Level L).
  static List<List<bool>> encode(String text) {
    _initGf();
    final rawBytes = utf8.encode(text);
    const size = 33;
    const totalCodewords = 100;
    const ecCodewords = 20;
    const dataCapacity = totalCodewords - ecCodewords; // 80 bytes

    // 1. Bit buffer
    final bits = <int>[];
    void writeBits(int val, int bitCount) {
      for (var i = bitCount - 1; i >= 0; i--) {
        bits.add((val >> i) & 1);
      }
    }

    final safeBytes = rawBytes.length > (dataCapacity - 2)
        ? rawBytes.sublist(0, dataCapacity - 2)
        : rawBytes;

    // Byte mode: 0100
    writeBits(4, 4);
    // Character count indicator: 8 bits
    writeBits(safeBytes.length, 8);
    for (final b in safeBytes) {
      writeBits(b, 8);
    }
    // Terminator
    final maxBits = dataCapacity * 8;
    for (var i = 0; i < 4 && bits.length < maxBits; i++) {
      bits.add(0);
    }
    // Pad to byte boundary
    while (bits.length % 8 != 0 && bits.length < maxBits) {
      bits.add(0);
    }
    if (bits.length > maxBits) {
      bits.removeRange(maxBits, bits.length);
    }
    while (bits.length % 8 != 0) {
      bits.add(0);
    }

    // Convert to bytes
    final dataBytes = <int>[];
    for (var i = 0; i < bits.length; i += 8) {
      var byteVal = 0;
      for (var b = 0; b < 8; b++) {
        final bit = (i + b < bits.length) ? bits[i + b] : 0;
        byteVal = (byteVal << 1) | bit;
      }
      dataBytes.add(byteVal);
    }
    // Pad bytes alternating 0xEC and 0x11
    final padBytes = [0xEC, 0x11];
    var padIdx = 0;
    while (dataBytes.length < dataCapacity) {
      dataBytes.add(padBytes[padIdx % 2]);
      padIdx++;
    }
    if (dataBytes.length > dataCapacity) {
      dataBytes.removeRange(dataCapacity, dataBytes.length);
    }

    // 2. Error correction
    final ecBytes = _calculateEcCodewords(dataBytes, ecCodewords);
    final allCodewords = [...dataBytes, ...ecBytes];

    // 3. Matrix setup
    final matrix = List.generate(size, (_) => List.filled(size, false));
    final reserved = List.generate(size, (_) => List.filled(size, false));

    // Place finder patterns
    void placeFinder(int r, int c) {
      for (var dy = -1; dy <= 7; dy++) {
        for (var dx = -1; dx <= 7; dx++) {
          final py = r + dy;
          final px = c + dx;
          if (py >= 0 && py < size && px >= 0 && px < size) {
            reserved[py][px] = true;
            if (dy >= 0 && dy <= 6 && dx >= 0 && dx <= 6) {
              if (dy == 0 || dy == 6 || dx == 0 || dx == 6 || (dy >= 2 && dy <= 4 && dx >= 2 && dx <= 4)) {
                matrix[py][px] = true;
              } else {
                matrix[py][px] = false;
              }
            } else {
              matrix[py][px] = false;
            }
          }
        }
      }
    }

    placeFinder(0, 0);
    placeFinder(0, size - 7);
    placeFinder(size - 7, 0);

    // Alignment pattern centered at (26, 26)
    for (var dy = -2; dy <= 2; dy++) {
      for (var dx = -2; dx <= 2; dx++) {
        final py = 26 + dy;
        final px = 26 + dx;
        reserved[py][px] = true;
        if (dy.abs() == 2 || dx.abs() == 2 || (dy == 0 && dx == 0)) {
          matrix[py][px] = true;
        } else {
          matrix[py][px] = false;
        }
      }
    }

    // Timing patterns
    for (var i = 8; i < size - 8; i++) {
      reserved[6][i] = true;
      matrix[6][i] = (i % 2 == 0);
      reserved[i][6] = true;
      matrix[i][6] = (i % 2 == 0);
    }

    // Dark module at (25, 8)
    reserved[25][8] = true;
    matrix[25][8] = true;

    // Reserve format information areas
    for (var i = 0; i <= 8; i++) {
      reserved[8][i] = true;
      reserved[i][8] = true;
    }
    for (var i = size - 8; i < size; i++) {
      reserved[8][i] = true;
    }
    for (var i = size - 7; i < size; i++) {
      reserved[i][8] = true;
    }

    // 4. Place data bits in zig-zag columns
    final allBits = <int>[];
    for (final cw in allCodewords) {
      for (var b = 7; b >= 0; b--) {
        allBits.add((cw >> b) & 1);
      }
    }

    var bitIdx = 0;
    var upwards = true;
    for (var right = size - 1; right > 0; right -= 2) {
      if (right == 6) right--;
      final colA = right;
      final colB = right - 1;
      final rows = upwards ? List.generate(size, (i) => size - 1 - i) : List.generate(size, (i) => i);
      for (final r in rows) {
        for (final c in [colA, colB]) {
          if (!reserved[r][c]) {
            final bit = bitIdx < allBits.length ? allBits[bitIdx++] : 0;
            final mask = ((r + c) % 2 == 0);
            matrix[r][c] = mask ? (bit == 0) : (bit == 1);
          }
        }
      }
      upwards = !upwards;
    }

    // 5. Format info for Level L, mask 0
    const formatBits = 0x77C4;
    for (var i = 0; i < 15; i++) {
      final bit = ((formatBits >> (14 - i)) & 1) == 1;
      if (i < 6) {
        matrix[8][i] = bit;
      } else if (i == 6) {
        matrix[8][7] = bit;
      } else if (i == 7) {
        matrix[8][8] = bit;
      } else if (i == 8) {
        matrix[7][8] = bit;
      } else {
        matrix[14 - i][8] = bit;
      }

      if (i < 7) {
        matrix[size - 1 - i][8] = bit;
      } else {
        matrix[8][size - 15 + i] = bit;
      }
    }

    return matrix;
  }

  /// Generates clean, compact SVG markup for embedding in HTML print layouts.
  static String toSvg(String text, {double size = 80}) {
    final matrix = encode(text);
    final count = matrix.length;
    final pathBuf = StringBuffer();
    for (var r = 0; r < count; r++) {
      var c = 0;
      while (c < count) {
        if (matrix[r][c]) {
          final startX = c;
          while (c < count && matrix[r][c]) {
            c++;
          }
          final runLen = c - startX;
          pathBuf.write('M$startX,${r}h${runLen}v1h-${runLen}z ');
        } else {
          c++;
        }
      }
    }
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 $count $count" width="$size" height="$size" shape-rendering="crispEdges">'
        '<rect width="$count" height="$count" fill="#ffffff"/>'
        '<path fill="#000000" d="$pathBuf"/>'
        '</svg>';
  }
}

/// Custom painter for rendering the QR matrix onto Flutter canvases.
class _NhisQrPainter extends CustomPainter {
  final List<List<bool>> matrix;

  const _NhisQrPainter(this.matrix);

  @override
  void paint(Canvas canvas, Size size) {
    final count = matrix.length;
    if (count == 0) return;
    final cellWidth = size.width / count;
    final cellHeight = size.height / count;

    final bgPaint = Paint()..color = Colors.white;
    canvas.drawRect(Offset.zero & size, bgPaint);

    final blackPaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.fill;

    for (var r = 0; r < count; r++) {
      for (var c = 0; c < count; c++) {
        if (matrix[r][c]) {
          canvas.drawRect(
            Rect.fromLTWH(c * cellWidth, r * cellHeight, cellWidth, cellHeight),
            blackPaint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _NhisQrPainter oldDelegate) => oldDelegate.matrix != matrix;
}

/// On-screen Flutter widget rendering the official NHIS Claim reference QR code.
class NhisClaimQrWidget extends StatelessWidget {
  final NhisClaimDraft claim;
  final double size;

  const NhisClaimQrWidget({
    super.key,
    required this.claim,
    this.size = 80,
  });

  @override
  Widget build(BuildContext context) {
    final payload = NhisClaimQrPayload.buildPayload(claim);
    final matrix = NhisQrEncoder.encode(payload);

    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFD1D5DB)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Tooltip(
        message: 'Secure NHIA Verification Reference\n$payload',
        child: CustomPaint(
          size: Size(size, size),
          painter: _NhisQrPainter(matrix),
        ),
      ),
    );
  }
}
