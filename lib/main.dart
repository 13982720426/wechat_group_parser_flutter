import 'package:flutter/material.dart';
import 'package:wechat_group_parser_flutter/screens/main_screen.dart';

void main() {
  runApp(const WeChatGroupParserApp());
}

class WeChatGroupParserApp extends StatelessWidget {
  const WeChatGroupParserApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '微信加群链接解析器',
      theme: ThemeData(
        primarySwatch: Colors.green,
        brightness: Brightness.light,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        fontFamily: 'Sans',
        // 自定义主题颜色
        primaryColor: Colors.green[700],
        colorScheme: ColorScheme.fromSwatch(primarySwatch: Colors.green)
            .copyWith(secondary: Colors.blue[600]),
        // 自定义按钮主题
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ),
      darkTheme: ThemeData(
        primarySwatch: Colors.green,
        brightness: Brightness.dark,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      themeMode: ThemeMode.system,
      home: MainScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
