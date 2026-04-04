# PM2 GUI

[English README](README.md)

`PM2 GUI` 是一个原生 macOS 应用，用来以图形界面方式管理本机 PM2 进程，并提供一个轻量的菜单栏入口。

它适合已经在本地使用 `pm2` 的开发者，希望不用长期停留在终端，也能方便地查看进程、日志和执行常用操作。

## 功能特性

- 基于 SwiftUI 的原生 macOS 应用
- 进程列表，显示状态、CPU、内存、重启次数、运行时长
- 进程详情页，可执行启动、停止、重启、重载、删除
- 日志查看器，支持 stdout / stderr 切换、过滤和自动刷新
- 可从脚本路径或可执行文件路径启动新应用
- 支持可选解释器字段，包括 `none`
- 支持 `save`、`resurrect` 和环境诊断等 PM2 常用操作
- 支持菜单栏快速查看与操作
- 支持中英文界面切换

## 界面截图

### 进程界面

![进程界面](scripts/img/%E8%BF%9B%E7%A8%8B%E7%95%8C%E9%9D%A2.png)

### 日志界面

![日志界面](scripts/img/%E6%97%A5%E5%BF%97%E7%95%8C%E9%9D%A2.png)

### 设置界面

![设置界面](scripts/img/%E8%AE%BE%E7%BD%AE%E7%95%8C%E9%9D%A2.png)

### 菜单栏弹窗

![菜单栏弹窗](scripts/img/%E8%8F%9C%E5%8D%95%E6%A0%8F%E5%BC%B9%E7%AA%97.png)

## 示例：使用 `interpreter none` 启动命令

如果你想对应下面这条命令：

```bash
pm2 start gitnexus --name gitnexus-mcp --interpreter none -- mcp
```

在应用的 `启动新应用` 弹窗里可以这样填写：

- `名称`：`gitnexus-mcp`
- `脚本或可执行文件路径`：`gitnexus` 的绝对路径
- `解释器`：`none`
- `参数`：`mcp`

## 常用示例：启动一个 Node 服务脚本

例如下面这种常见 PM2 命令：

```bash
pm2 start /Users/you/project/server.js --name api -- --port 3000
```

在应用的 `启动新应用` 弹窗里可以这样填写：

- `名称`：`api`
- `脚本或可执行文件路径`：`/Users/you/project/server.js`
- `解释器`：留空
- `参数`：`--port 3000`

## 运行要求

- macOS 14 或更高版本
- 本机已安装 `pm2`
- 本机环境中可正常使用 `node`

应用本身不会内置 PM2，而是直接调用你本机的 `pm2` 命令。

## 安装

仓库里已经提交了未签名的打包产物，位于 [`dist/`](dist)：

- [`dist/PM2GUI.app`](dist/PM2GUI.app)
- [`dist/PM2GUI.dmg`](dist/PM2GUI.dmg)

你可以直接打开 DMG，然后把 `PM2GUI.app` 拖到 `Applications`。

## 从源码构建

使用 Xcode 打开：

1. 打开 Xcode
2. 选择 `Open Existing Project`
3. 选择 [`Package.swift`](Package.swift)
4. 运行 `PM2GUI` 可执行目标

也可以在终端里构建和打包：

```bash
swift build
./scripts/package-macos-app.sh
```

打包产物会输出到 `dist/`。

## 项目结构

- [`Sources/`](Sources)：应用源码
- [`Tests/`](Tests)：XCTest 测试
- [`scripts/`](scripts)：打包和图标生成脚本
- [`Packaging/`](Packaging)：应用图标和打包资源
- [`docs/`](docs)：架构、MVP、状态和实现说明

## 当前范围

当前项目主要聚焦于 macOS 下的本地 PM2 管理：

- 查看 PM2 进程
- 管理进程生命周期
- 查看日志
- 诊断本地 `pm2` / `node` 环境
- 打包成 `.app` 和 `.dmg`

暂不包含远程 PM2 管理能力。

## 备注

- 当前打包流程不包含签名
- 应用可以自动发现常见的 PM2 安装路径
- 如果应用里访问不到 PM2 或 Node，可在设置页检查并调整路径
