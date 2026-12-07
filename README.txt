my-first-app — 用 GitHub 在手机上生成 APK
由 Code Studio 生成


把这个工程上传到 GitHub，云端自动编译出 TodoList.apk，
全程只用手机浏览器，不需要电脑。


根目录：AndroidManifest.xml、build.sh、icon-512.png、README.txt、.gitignore
assets/index.html 应用界面
src/com/codestudio/todo/MainActivity.java 安卓外壳
res/values/strings.xml 应用名称
res/values/colors.xml 图标背景色
res/mipmap-anydpi-v26/ic_launcher.xml 图标配置
.github/workflows/build-apk.yml 云端编译配置
（各尺寸图标会在编译时由 icon-512.png 自动生成，不用手动上传）


1. 打开仓库页面，点 Add file -> Upload files，
上传根目录的 5 个文件（AndroidManifest.xml、build.sh、icon-512.png、README.txt、.gitignore）。
2. 其余 6 个文件逐个创建：点 Add file -> Create new file，
在文件名框输入完整路径（输入 / 会自动建文件夹），
例如 assets/index.html、.github/workflows/build-apk.yml，
然后把对应文件的内容粘贴进去（可用 Acode 打开原文件全选复制），
点 Commit changes 保存。
3. 全部传完后，打开 Actions 页，点 Build APK -> Run workflow。
4. 等约 2-4 分钟变绿，点进运行记录，在 Artifacts 下载 APK 安装。


- 换界面：用 Code Studio 生成单文件应用，内容替换 assets/index.html。
- 改名称：改 res/values/strings.xml。
- 换图标：替换 icon-512.png（512x512 PNG）。
- 改版本：改 AndroidManifest.xml 的 versionCode / versionName。
改完后重新上传对应文件，再运行一次 Build APK 即可。

说明：APK 使用调试签名，可直接安装测试；上架 Google Play 需要
正式签名与 25 美元开发者账号。
