# VibePet（桌宠）

一个使用 Swift 和 AppKit 制作的 macOS 桌面宠物。小角色会以透明窗口悬浮在桌面最上层，可以播放待机动画、自动散步、拖动位置，并通过 AIHubMix 进行聊天。

> 当前项目主要用于学习和演示 macOS 桌面应用开发。

## 功能

- 透明、无标题栏的 140 × 140 像素桌宠窗口
- 像素风图片锐利显示
- 循环播放待机逐帧动画
- 随机向左或向右散步，并自动返回起始位置
- 按住角色身体拖动，透明区域不会拦截桌面点击
- macOS 原生右键菜单
  - 打招呼
  - 聊天
  - 暂停／继续动画
  - 退出应用
- 类似 iMessage 的聊天窗口
- 通过 AIHubMix 接入真实 AI 回复
- AI 回复打字机效果
- API Key、模型名称和接口地址仅保存在本机

## 系统要求

- macOS 12 或更高版本
- Apple Silicon 或 Intel Mac
- 从源码构建时需要安装 Xcode Command Line Tools

## 从源码运行

克隆仓库：

```bash
git clone https://github.com/guoa8084-tech/VibePet.git
cd VibePet
```

使用 Swift Package Manager 编译并运行：

```bash
swift run
```

也可以生成可双击运行的 `.app`：

```bash
./build.sh
open build/VibePet.app
```

## 配置 AIHubMix

1. 运行桌宠。
2. 右键点击桌宠，选择“聊天”。
3. 点击聊天窗口右上角的“AI 配置”。
4. 填写以下内容：
   - **API Key**：在 AIHubMix 控制台创建的密钥
   - **模型名称**：该 Key 有权限使用的模型 ID
   - **接口地址**：`https://aihubmix.com/v1/chat/completions`
5. 点击“保存”，然后在聊天窗口发送消息。

配置文件保存在：

```text
~/Library/Application Support/VibePet/aihubmix-config.json
```

该文件只存在于用户本机，不会被提交到 Git。请勿把 API Key 写进源码、截图或公开分享。

## 打包 Mac App

执行：

```bash
./package.sh
```

打包完成后会在 `dist` 目录生成：

```text
dist/桌宠.app
dist/桌宠-macOS.zip
```

压缩包可以发送给其他 Mac 用户。由于当前版本使用本地临时签名，并未使用 Apple Developer ID 公证，首次打开时 macOS 可能提示“无法验证开发者”。此时可以：

1. 在 Finder 中右键点击“桌宠.app”。
2. 选择“打开”。
3. 在确认窗口中再次点击“打开”。

每位使用者都需要在自己的电脑上配置 AIHubMix API Key，安装包不包含任何密钥。

## 项目结构

```text
Sources/VibePet/
├── main.swift                  # 桌宠窗口、动画、走动、拖动和右键菜单
├── ChatWindowController.swift  # 聊天窗口和配置界面
├── AIHubMixService.swift       # 本地配置存储和 AIHubMix 请求
└── Resources/                  # 图标与逐帧动画素材

build.sh                        # 构建通用架构 Mac App
package.sh                      # 生成可分享的应用与 ZIP 包
Info.plist                      # macOS 应用配置
```

## 隐私与安全

- AIHubMix API Key 不在仓库中。
- 本地配置文件权限被限制为仅当前用户可读写。
- `dist`、构建缓存及密钥配置均已加入 `.gitignore`。
- 对话请求会发送到用户配置的接口地址，请自行了解对应服务的隐私政策。

## 素材说明

仓库中的角色图片仅用于个人学习与技术演示。相关角色形象及素材权利归原权利人所有，请勿直接用于商业用途。

## License

当前仓库暂未附加开源许可证。这意味着代码默认保留全部权利；如需复用或分发，请先联系仓库所有者。
