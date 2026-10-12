import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hocgiaoly_v1/core/app_state.dart';
import 'package:hocgiaoly_v1/core/profile.dart';
import 'package:hocgiaoly_v1/core/sync/sync.dart';
import 'package:hocgiaoly_v1/features/parent_class/basket_reporter.dart';

import 'family_env.dart';

void main() {
  /// Thêm hoa (kèm ghi chú riêng tư) vào hồ sơ đang dùng vào các ngày cho trước.
  void addFlowers(Map<String, List<FlowerKind>> byDay) {
    final pr = AppState.i.progress;
    byDay.forEach((d, kinds) {
      for (final k in kinds) {
        pr.flowers.add(FlowerEvent(d, k, 'Cầu cho bà nội đang ốm'));
      }
    });
  }

  test('countFlowers: đếm theo loại trong tuần, chỉ từ ngày phụ huynh đồng ý', () {
    final f = [
      FlowerEvent('2026-10-04', FlowerKind.prayer),
      FlowerEvent('2026-10-05', FlowerKind.prayer),
      FlowerEvent('2026-10-07', FlowerKind.mass),
      FlowerEvent('2026-10-11', FlowerKind.deed),
      FlowerEvent('2026-10-12', FlowerKind.prayer),
    ];
    expect(BasketReporter.countFlowers(f, DateTime(2026, 10, 5), DateTime(2026, 10, 11)),
        {'prayer': 1, 'mass': 1, 'deed': 1});
    expect(BasketReporter.countFlowers(f, DateTime(2026, 10, 5), DateTime(2026, 10, 11), since: '2026-10-07'),
        {'mass': 1, 'deed': 1});
  });

  test('chỉ góp khi phụ huynh bật; ẩn danh (không tên, không mã cá nhân, không ghi chú); mỗi tuần một lần', () async {
    final env = await setUpFamily(register: false);
    final p = AppState.i.active!;
    addFlowers({
      '2026-10-03': [FlowerKind.prayer], // tuần trước nữa — không tính
      '2026-10-05': [FlowerKind.prayer, FlowerKind.prayer],
      '2026-10-08': [FlowerKind.mass],
      '2026-10-11': [FlowerKind.sacrifice],
      '2026-10-13': [FlowerKind.deed], // tuần này — tuần sau mới góp
    });

    // Chưa đồng ý → không có gì.
    expect(await BasketReporter.i.run(), 0);
    expect(env.sync.writer.ops, isEmpty);

    // Phụ huynh bật từ đầu tuần trước (giả lập ngày đồng ý).
    await BasketReporter.i.setConsent(p, true);
    await env.sync.prefs!.setString(BasketReporter.sinceKey, jsonEncode({p.id: '2026-10-01'}));
    expect(p.classFlowers, isTrue);
    expect(await BasketReporter.i.run(), 1);
    final op = env.sync.writer.ops.single;
    expect(op.a, Act.basketAdd);
    expect(op.p['tuan'], '2026-W41');
    expect(op.p['counts'], {'prayer': 2, 'mass': 1, 'sacrifice': 1});
    expect(op.p.keys.toSet(), {'c', 'tuan', 'counts', 'g'});
    final wire = jsonEncode(op.toWire());
    for (final secret in [codeAn, 'TABP-5FP9-V37E', p.name, p.id, 'bà nội', 'Maria']) {
      expect(wire, isNot(contains(secret)), reason: secret);
    }

    // Cùng tuần chạy lại → không góp lần nữa.
    expect(await BasketReporter.i.run(), 0);
    await env.sync.writer.flush();
    expect(env.api.callsOf('basket.add'), hasLength(1));
    expect(env.api.callsOf('basket.add').single.p['counts'], {'prayer': 2, 'mass': 1, 'sacrifice': 1});

    // Tuần sau: góp hoa của tuần này.
    expect(await BasketReporter.i.run(now: DateTime(2026, 10, 20, 9)), 1);
    expect(env.sync.writer.ops.single.p['counts'], {'deed': 1});
    expect(env.sync.writer.ops.single.p['tuan'], '2026-W42');

    // Tắt → không góp nữa.
    await BasketReporter.i.setConsent(p, false);
    expect(await BasketReporter.i.run(now: DateTime(2026, 10, 27, 9)), 0);
  });

  test('chỉ đếm hoa từ ngày phụ huynh đồng ý; hồ sơ chưa liên kết không thể bật', () async {
    final env = await setUpFamily(register: false);
    final p = AppState.i.active!;
    addFlowers({
      '2026-10-06': [FlowerKind.prayer],
    });
    await BasketReporter.i.setConsent(p, true); // đồng ý 13/10 → hoa ngày 6/10 không tính
    expect(await BasketReporter.i.run(), 0);
    expect(env.sync.writer.ops, isEmpty);

    final q = AppState.i.addProfile(name: 'Bé', group: p.ageGroup);
    await BasketReporter.i.setConsent(q, true);
    expect(q.classFlowers, isFalse);
  });
}
