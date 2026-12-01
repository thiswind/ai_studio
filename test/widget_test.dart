import 'package:ai_studio/config/settings.dart';
import 'package:ai_studio/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('没配置时显示引导，点「去设置」能进设置页', (tester) async {
    // 出厂 baseUrl 预填了演示站点，所以「没配置」要显式把地址清空来表达。
    await tester.pumpWidget(const StudioApp(config: ModelConfig(baseUrl: '')));
    await tester.pump();
    expect(find.text('还差一步'), findsOneWidget);
    await tester.tap(find.text('去设置'));
    await tester.pumpAndSettle();
    expect(find.text('设置'), findsWidgets);
    expect(find.text('API Key'), findsOneWidget);
  });
}
