#!/usr/bin/env bash
set -E -e -u -o pipefail

/usr/bin/osascript <<'APPLESCRIPT'
set chatGPTPath to "/Applications/ChatGPT.app"
if application chatGPTPath is running then
    display dialog "应用代理需要重启 ChatGPT。请先等待正在执行的任务完成。" with title "ChatGPT 代理" buttons {"取消", "重启并使用代理"} default button "重启并使用代理" cancel button "取消"
    tell application chatGPTPath to quit
    repeat 150 times
        if application chatGPTPath is not running then exit repeat
        delay 0.2
    end repeat
    if application chatGPTPath is running then
        display dialog "ChatGPT 尚未退出。请完全退出后再打开代理入口。" with title "ChatGPT 代理" buttons {"好"} default button "好"
        error number -128
    end if
end if
APPLESCRIPT

exec /usr/bin/open -a /Applications/ChatGPT.app \
	--env HTTP_PROXY=http://10.6.12.95:3128 \
	--env HTTPS_PROXY=http://10.6.12.95:3128 \
	--env ALL_PROXY=http://10.6.12.95:3128 \
	--env http_proxy=http://10.6.12.95:3128 \
	--env https_proxy=http://10.6.12.95:3128 \
	--env all_proxy=http://10.6.12.95:3128 \
	--env NO_PROXY=localhost,127.0.0.1,::1 \
	--env no_proxy=localhost,127.0.0.1,::1 \
	--args --proxy-server=http://10.6.12.95:3128 '--proxy-bypass-list=<-loopback>;localhost;127.0.0.1;[::1]'
