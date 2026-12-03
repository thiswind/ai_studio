# 看唱改（ai_studio）

手机直连大模型的 Flutter 教学示例。拍一张照片让模型说说里面有什么，说一段话让它做一首歌，选一张图用一句话让它改。

三个功能都在手机上直接调用大模型接口，**不经过自己的服务器**——这是它和同系列的「留言墙」最大的区别：留言墙演示的是手机怎么和自己的后端配合，看唱改演示的是手机怎么直接调大模型。

## 界面预览

<table>
<tr><td width="33%" align="center"><img src="screenshots/ios_02_home.png?v=2" width="100%" alt="iOS 首页" /></td><td width="33%" align="center"><img src="screenshots/ios_03_vision.png?v=2" width="100%" alt="iOS 看照片" /></td><td width="33%" align="center"><img src="screenshots/ios_04_vision_result.png?v=2" width="100%" alt="iOS 看照片结果" /></td></tr>
<tr><td colspan="3" align="center"><em>iOS</em></td></tr>
</table>

<table>
<tr><td width="33%" align="center"><img src="screenshots/ios_05_music_result.png?v=2" width="100%" alt="iOS 做首歌" /></td><td width="33%" align="center"><img src="screenshots/ios_06_edit.png?v=2" width="100%" alt="iOS 改照片" /></td><td width="33%" align="center"><img src="screenshots/ios_07_settings.png?v=2" width="100%" alt="iOS 设置" /></td></tr>
<tr><td colspan="3" align="center"><em>iOS</em></td></tr>
</table>

<table>
<tr><td width="50%" align="center"><img src="screenshots/ios_08_about.png?v=2" width="100%" alt="iOS 关于" /></td><td width="50%" align="center"><img src="screenshots/ios_01_onboarding.png?v=2" width="100%" alt="iOS 首次启动引导" /></td></tr>
<tr><td colspan="2" align="center"><em>iOS：关于页 · 首次启动引导</em></td></tr>
</table>

<table>
<tr><td width="25%" align="center"><img src="screenshots/android_01_home.png?v=2" width="100%" alt="Android 首页" /></td><td width="25%" align="center"><img src="screenshots/android_02_vision.png?v=2" width="100%" alt="Android 看照片" /></td><td width="25%" align="center"><img src="screenshots/android_02_music.png?v=2" width="100%" alt="Android 做首歌" /></td><td width="25%" align="center"><img src="screenshots/android_04_settings.png?v=2" width="100%" alt="Android 设置" /></td></tr>
<tr><td colspan="4" align="center"><em>Android（模拟器截图）</em></td></tr>
</table>

## 下载安装

- **iOS**：已上架 App Store，[App Store 页面](https://apps.apple.com/hk/app/id6841848292)（港澳台及其他国家/地区可下载；因需先完成安全评估，中国大陆区暂未上架）
- **Android**：扫码或从 [Releases](https://github.com/thiswind/ai_studio/releases/latest) 下载 APK 安装

<table>
<tr><td width="25%" align="center"><img src="screenshots/download_qr.png" width="100%" alt="Android 版下载二维码" /></td></tr>
</table>

扫码后若微信拦截下载，请点右上角菜单 →「在浏览器打开」，浏览器下载后点击安装（需允许安装未知来源应用）。

**装好之后**：打开 App，到「设置」页填上你自己的 API Key（接口地址和模型 ID 已经填好），三个功能就都能用了。

## 功能

- **看照片**：拍照或从相册选一张，模型用中文说说里面有什么（多模态一问一答）
- **做首歌**：说一段话，模型写一首歌，带封面和播放（异步任务：提交、轮询、取结果）
- **改照片**：选一张图，一句话说想怎么改，模型在上面改（同一个接口换一个能出图的模型）

## 它演示了什么

| 功能 | 调用模式 | 对模型的要求 |
|:--|:--|:--|
| 看照片 | 一次请求拿结果 | 支持图片输入的多模态对话模型 |
| 改照片 | 一次请求拿结果（回答里带图） | 支持图像输出的对话模型 |
| 做首歌 | 提交 → 轮询 → 取结果 | 作曲模型（Suno） |

**设置页为什么只有「看照片 / 改照片」两个模型 ID，做首歌不用填？** 看和改走的是 OpenAI 兼容的对话接口（`/v1/chat/completions`）——这类接口一个入口对接几百个模型，必须指名用哪个（多模态理解选 `gemini-3.5-flash`，图像生成选 `gemini-3.1-flash-image`）。做首歌不一样：它走站点专用的 Suno 接口（`/suno/submit/music` 提交任务、`/suno/fetch/{任务号}` 轮询进度），这个接口本身就是作曲模型 Suno，没有别的可选，版本（`chirp-v6`）直接写死在请求体里。所以作曲不需要填模型 ID，接口地址和 API Key 复用同一个。

接口地址、API Key、模型 ID 在设置页填，存在手机本地。出厂预填的是课堂演示用的站点（[apinexus.pro](https://apinexus.pro)，OpenAI 兼容格式 + Suno 中转），换别家只改这几样，代码不动。

## 开发

```bash
flutter pub get
flutter test
flutter run -d <device-id>
```

支持 iOS 与 Android 双平台，带深色模式。App 图标和启动屏用 `flutter_launcher_icons` / `flutter_native_splash` 生成，源图在 `assets/`。

```
lib/
├── main.dart                 入口：首次引导 → 首页
├── theme.dart                颜色、字号、圆角（浅色 / 深色）
├── config/settings.dart      接口地址 / API Key / 模型 ID 的保存与读取
├── api/
│   ├── chat_client.dart      看照片 / 改照片（OpenAI 兼容 chat/completions）
│   └── music_client.dart     做首歌（提交 + 轮询）
└── pages/
    ├── home_page.dart        工作台：三张工具卡
    ├── onboarding_page.dart  首次启动的三步介绍
    ├── vision_page.dart      看照片
    ├── music_page.dart       做首歌
    ├── edit_page.dart        改照片
    ├── settings_page.dart    设置
    └── about_page.dart       关于
```

Android 签名：Release 里的 APK 为 debug 签名，课堂用够；要正式签名，构建机放置 `android/key.properties`（不入库）。

## 隐私

API Key 只存储在设备本地（SharedPreferences），不会上传到任何地方；照片只发给你在设置页填的模型服务商。[MIT License](LICENSE)
