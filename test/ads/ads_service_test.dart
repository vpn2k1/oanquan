import 'package:flutter_test/flutter_test.dart';
import 'package:o_quan_viet/app/ads/ads_service.dart';

void main() {
  test('không cấp lượt khi quảng cáo tắt hoặc chưa tải', () async {
    final enabled = AdsService.enabled;
    addTearDown(() => AdsService.enabled = enabled);
    AdsService.enabled = false;
    expect(await AdsService.showRewarded(), isFalse);
  });
}
