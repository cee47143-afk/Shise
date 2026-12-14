# 拾色 · Agent 入口

仅在用户请求安装、更新、学习使用或排查拾色时，按以下顺序操作。

1. 自行完整读取仓库根目录的 [AI-GUIDE.txt](./AI-GUIDE.txt)。本地工作区直接读文件，网页访问可打开同一仓库默认分支上的文件，或读取 https://api.github.com/repos/cee47143-afk/Shise/contents/AI-GUIDE.txt （请求头 `Accept: application/vnd.github.raw+json`）。
2. 先了解用户需求、目标电脑和已有安装情况，再按指南选择路径。不要把查找或传递指南的工作交给用户。
3. 如果无法读取指南，说明访问限制，暂停自动安装。不要猜测下载地址，不要运行仓库的开发脚本。

项目开发、代码审查和构建任务不触发用户安装流程。
