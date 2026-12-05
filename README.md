# PowerShell 脚本控制台

双击 `Start.vbs` 打开桌面控制台（不显示黑色命令行窗口），选择存放 `.ps1` 的目录，选中脚本后点击“运行脚本”，也可以双击脚本运行。可搜索文件名、包含子目录、输入参数、查看日志和停止脚本。

使用 Windows 自带的 Windows PowerShell 5.1，无需安装依赖。每个脚本在独立进程中运行，工作目录为脚本所在目录。单次只运行一个脚本。

参数示例：`-Name "张三" -Count 3`。路径含空格时请使用双引号。

脚本采用非交互方式运行，不支持 `Read-Host`、密码输入或交互式终端；请通过参数提供输入。需要 PowerShell 7 或管理员权限的脚本暂不适用。停止仅终止直接运行的 PowerShell 进程，脚本自行创建的后台进程可能继续运行。

启动命令中的 `ExecutionPolicy Bypass` 仅对当前进程生效，不更改系统策略；只运行你信任的脚本。

## Script folders
Default folder: Scripts. Put scripts in Scripts/A or create other nested category folders. The UI shows the actual folder hierarchy, including empty folders. Click Refresh after adding or moving files. Search keeps parent folders of matching scripts. Directory links and junctions are skipped.
