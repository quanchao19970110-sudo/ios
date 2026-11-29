# P4-CAN for iPhone

App 直接打开板子提供的网页，页面和实时数据来自板子。默认地址是 `http://192.168.4.1/`。App 适用于 iOS 17 和更新版本。

## 安装到 iPhone

1. 在 Mac 上用 Xcode 打开 `P4CAN.xcodeproj`。
2. 选择 `P4CAN` target，在 Signing & Capabilities 里选择你的 Team。如果 Xcode 提示 Bundle Identifier 被占用，请改成你自己的唯一标识。
3. 连接并信任 iPhone，按 Xcode 提示启用开发者模式，选择这台 iPhone 后点击 Run。

## 连接和验收

1. 确保板子供电，在 iPhone 的 Wi-Fi 设置里加入 `P4-CAN-0000` 或板子当前广播的 P4-CAN 热点，密码使用你为板子设置的值。热点可以没有互联网，请保持连接。
2. 打开 P4-CAN App。若地址不同，点齿轮修改为板子的局域网 IPv4 地址。
3. 确认网页打开并显示板子实时数据。关闭板子或切换 Wi-Fi 后点重连，确认可看到断线提示。重新加入热点后，再点一次重连。
4. 如需导出 CSV，使用固件网页现有的导出按钮，文件完成后可通过系统分享面板保存。

如果 App 连不上，可先在同一 Wi-Fi 下用 iPhone 的 Safari 打开 `http://192.168.4.1/`，确认手机可以访问板子。当前交付是 Xcode 源码工程，Windows 上无法完成 iOS 编译、签名或真机验收。

## 生成用于自签的 IPA

在装有 Xcode 的 Mac 上，从工程目录执行 `bash build-ipa.sh`。输出为 `dist/P4CAN-unsigned.ipa`。

也可以把工程根目录里的文件放入自己的 GitHub 私有仓库，再从 Actions 手动运行 `Build unsigned iOS IPA`。仓库无需添加证书或 Apple 账号。运行成功后，下载 Artifacts 中的压缩包并解压得到 IPA，再交给你的签名工具。
