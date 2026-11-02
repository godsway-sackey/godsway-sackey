import 'package:health_centre_app/gs_domain_common.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('EntityId', () {
    test('generates valid UUID v4 format', () {
      final id = EntityId.generate();
      expect(id.value, matches(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$'));
    });

    test('generates prefixed ID', () {
      final id = EntityId.generate('FAC');
      expect(id.value, startsWith('FAC-'));
    });

    test('equality works correctly', () {
      const id1 = EntityId('123');
      const id2 = EntityId('123');
      const id3 = EntityId('456');

      expect(id1, equals(id2));
      expect(id1, isNot(equals(id3)));
    });
  });

  group('Result', () {
    test('Success folds correctly', () {
      const result = Success<int, String>(42);
      final value = result.fold(
        onSuccess: (v) => v * 2,
        onFailure: (e) => 0,
      );
      expect(value, equals(84));
      expect(result.isSuccess, isTrue);
      expect(result.isFailure, isFalse);
      expect(result.valueOrNull, equals(42));
      expect(result.errorOrNull, isNull);
    });

    test('Failure folds correctly', () {
      const result = Failure<int, String>('error_code');
      final value = result.fold(
        onSuccess: (v) => v * 2,
        onFailure: (e) => -1,
      );
      expect(value, equals(-1));
      expect(result.isSuccess, isFalse);
      expect(result.isFailure, isTrue);
      expect(result.valueOrNull, isNull);
      expect(result.errorOrNull, equals('error_code'));
    });

    test('map transforms success value', () {
      const result = Success<int, String>(10);
      final mapped = result.map((v) => 'Count: $v');
      expect(mapped, equals(const Success<String, String>('Count: 10')));
    });

    test('map passes through failure', () {
      const result = Failure<int, String>('err');
      final mapped = result.map((v) => 'Count: $v');
      expect(mapped, equals(const Failure<String, String>('err')));
    });
  });

  group('ProvenanceMetadata', () {
    test('serializes and deserializes cleanly', () {
      final now = DateTime.now().toUtc();
      final prov = ProvenanceMetadata(
        sourceFacilityId: 'FAC-001',
        recordedByUserId: 'USER-123',
        recordedAt: now,
        sourceAppName: 'StockCare',
        appVersion: '1.0.0',
      );

      final json = prov.toJson();
      final parsed = ProvenanceMetadata.fromJson(json);

      expect(parsed.sourceFacilityId, equals('FAC-001'));
      expect(parsed.recordedByUserId, equals('USER-123'));
      expect(parsed.recordedAt.millisecondsSinceEpoch, equals(now.millisecondsSinceEpoch));
      expect(parsed.sourceAppName, equals('StockCare'));
      expect(parsed.appVersion, equals('1.0.0'));
      expect(parsed, equals(prov));
    });
  });

  group('PageRequest & Page', () {
    test('calculates offsets and pagination metadata', () {
      const req = PageRequest(pageNumber: 3, pageSize: 15);
      expect(req.offset, equals(30));

      const page = Page<String>(
        items: ['a', 'b'],
        totalCount: 50,
        pageNumber: 3,
        pageSize: 15,
      );

      expect(page.totalPages, equals(4));
      expect(page.hasNextPage, isTrue);
      expect(page.hasPreviousPage, isTrue);
    });
  });
}
