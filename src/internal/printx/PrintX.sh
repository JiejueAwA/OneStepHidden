#!//bin/env sh
Module_Path="/data/adb/modules"

KernelSu() {
	[ -f "/data/adb/ksud" ] && {
		S=$(/data/adb/ksud -V | awk '/ksud/{gsub("ksud ", ""); print substr($0,1,4)}')
		[ "$S" = "v0.3" ] && Module_Path="/data/adb/ksu/modules"
	}

}
KernelSu
# 设置Printx_thermal路径
Rubbish_Path="/data/adb/modules/onekeyhidden/internal/printx"

PrintX_conf="/data/media/0/Android/PrintX/清理垃圾/配置文件.conf"
[ ! -f $PrintX_conf ] && {
    mkdir -p "/data/media/0/Android/PrintX/清理垃圾"
    echo "####################
####################
####################
# Author:作者:& 酷安@只喝橘子味汽水
# WeChat: Suonian-XingHe       
# QQ: 699459180
####################
####################
####################
#以下选项.开启填入：true，关闭填入：false

# 是否启用空文件夹扫描检查 
# 默认开启
PrintX_A=true

# 检查的目录
# 默认为/data/media/0
PrintX_B=/data/media/0

# 是否检查子目录
# 默认关闭
PrintX_C=false
# 开启后将则将递归检查该目录下的所有子目录
# 关闭后则只检查该目录

# 是否启用黑名单检查
# 默认开启
PrintX_Blacklist_check=true
" > $PrintX_conf
    exit 255
} || source $PrintX_conf

PrintX_Times="/data/media/0/Android/PrintX/清理垃圾/Times"
if [ -f "$PrintX_Times" ]; then
    source "$PrintX_Times"
    else
    touch "$PrintX_Times"
fi

# 初始化计数器
DIR=${DIR:-0}
FILE=${FILE:-0}

PrintX_D () {
    for dir in "$1"/*; do
        [ -d "$dir" ] && {
            [ "$(command ls -A "$dir")" ] || {
                echo "$(date +"%Y-%m-%d %H:%M:%S") 删除空文件夹: $dir" >> /data/media/0/Android/PrintX/清理垃圾/Clear.log
                command rmdir "$dir"
                let DIR++
            }
            [ "${PrintX_C}" = true ] && PrintX_D "$dir"
        }
    done
}

PrintX_Blacklist () {
    [ ! -f /data/media/0/Android/PrintX/清理垃圾/黑名单.conf ] && {
        mkdir -p /data/media/0/Android/PrintX/清理垃圾
        echo "
/sdcard/AppTimer
/sdcard/Audiobooks
/sdcard/Alarms
/sdcard/com.miui.voiceassist
/sdcard/DkMiBrowserDemo
/sdcard/duilite
/sdcard/images
/sdcard/ramdump
/sdcard/tbs
/sdcard/qqstory
/sdcard/sogou
/sdcard/Ringtones
/sdcard/Podcasts
#所有" . "带开头的文件和文件夹
/data/media/0/.*
/data/media/0/DCIM/.*
/data/media/0/Documents/.*
/data/media/0/Pictures/.*
#yc.bak
/data/media/0/yc/uperf/log_uperf.txt.bak
/data/media/0/Android/log_uperf.txt.bak
/data/media/0/Android/panel_uperf.txt.bak
#这个文件的bak
/data/media/0/Android/FUCK-XXX.conf.bak
/data/media/0/com.tencent.mobileqq/
/data/media/0/ByteDownload/
/data/media/0/xinhao/
/data/media/0/xlDownload/
/data/media/0/p2plog/
/data/media/0/QQChess/
/data/media/0/msc/
/data/media/0/autonavi/
/data/media/0/bytedance/
/data/media/0/aweme_monitor/
/data/media/0/monitor/
/data/media/0/UZMap/
/data/media/0/amap/
/data/media/0/data/
/data/media/0/yplogfile/
/data/media/0/Notifications/
#垃圾com.***文件
/data/media/0/com.*
#bilibili(play版)缓存
/data/user/0/com.bilibili.app.in/code_cache/
/data/media/0/Android/data/com.ss.android.ugc.aweme/cache/
#美团
/data/user/0/com.sankuai.meituan/cache/
#微博相关
/data/media/0/1/
/data/media/0/sina/
/data/media/0/Android/sdk_patch/
#爱奇艺相关
/data/media/0/news_article/
#酷狗相关
/data/media/0/aliUnion_apk/
/data/media/0/com.kugou.android_KcSdk/
/data/media/0/kugou_down_c/
/data/media/0/storage/
/data/media/0/kugou/
#知乎缓存
/data/media/0/zhihu/
/data/media/0/ramfs_ext/
#夸克浏览器缓存
/data/media/0/com.quark.browser/
/data/media/0/ttscache/
#酷我音乐相关
/data/media/0/libs/
#小米游戏中心相关目录
/data/media/0/Xiaomi/
/data/media/0/migamecenter/
#网易云相关
/data/media/0/com.netease.cloudmusic/
#天翼云盘相关
/data/media/0/com.cn21.yj/
#QQ浏览器解压文件目录
/data/media/0/MasterArchive/
#软件运行产生的临时文件夹
/data/media/0/Catfish/
#浏览器产生的临时文件和缓存目录
/data/media/0/browser/
#讯飞输入法临时缓存目录
/data/media/0/iFlyIME/
#有道词典临时缓存目录和相关目录
/data/media/0/Youdao/
/data/media/0/documents/
/data/media/0/netease_pushservice/
#sdcard垃圾文件
/data/media/0/.thumbcache_idx_001
/data/media/0/.turing.dat
/data/media/0/.a.dat
/data/media/0/.tdck
/data/media/0/.td-3
/data/media/0/di.txt
/data/media/0/.zzz
/data/media/0/..*
/data/media/0/Android/24ea15
/data/media/0/Android/653505bcb1f5e4c0c03ec31cf0e309a0
#酷狗相关
/data/media/0/kgmusic.ver
#天翼云盘相关
/data/media/0/*_*_log.txt
#部分应用毒瘤unity引擎
/sdcard/unity_jail
#未知文件夹
/data/media/0/Download/thumbs/
#未知文件
/data/media/0/Download/.tdck
/data/media/0/Download/.td-3
/data/media/0/Download/.common
/data/media/0/Download/.thumbcache_idx_001
#未知文件
/data/media/0/Android/.*
/data/media/0/Android/ANDROID.PERMISSION.TEST
#QQ专清
/data/media/0/Android/data/com.tencent.mobileqq/files/tbs/file_locks/
/data/media/0/Android/data/com.tencent.mobileqq/files/tencent/MobileQQ/data/longMsgList.ini
/data/media/0/Android/data/com.tencent.mobileqq/qzone/video_cache/
/data/media/0/Android/data/com.tencent.mobileqq/qzone/zip_cache/
/data/media/0/Android/data/com.tencent.mobileqq/files/tencent/MobileQQ/ocr/cache/
/data/media/0/Android/data/com.tencent.mobileqq/files/tencent/MobileQQ/chatpic/chatraw/3b2/
/data/media/0/Android/data/com.tencent.mobileqq/files/tencent/MobileQQ/chatpic/chatthumb/
#QQ svip图标，进场特效<占用巨大>
/data/user/0/com.tencent.mobileqq/files/files/vas_material_folder/troop_enter_effect/*
/data/user/0/com.tencent.mobileqq/files/files/vas_material_folder/poke/*
#QQ图片缓存⚠⚠⚠<选择删除，不删除在前面添加#号>，删掉了要重新下载⚠⚠⚠
#/data/user/0/com.tencent.mobileqq/cache/
#QQ表情缓存<删掉会重新加载>
/data/user/0/com.tencent.mobileqq/cache/
#QQ未知缓存<占用一般，貌似和QQ摄像头有关>
/data/user/0/com.tencent.mobileqq/app_lib/qq_bundle_new/
#QQ. SIVIP/进场特效缓存总目录
/data/user/0/com.tencent.mobileqq/files/files/vas_material_folder/
#微信专清
/data/media/0/Android/data/com.tencent.mm/cache/
/data/media/0/Android/data/com.tencent.mm/MicroMsg/xlog/
#微信视频/图片缓存，删掉不影响继续观看，查看.
#示例路径:/data/user/0/com.tencent.mm/MicroMsg/2b124f32e3a78a7af00f5835662d5c2b/video/
#其中的2b124f32e3a78a7af00f5835662d5c2b文件夹未随机名，每个手机，每个微信版本的随机名都不一样，有需要的可以自行寻找路径<这玩意占用非常大！>
#/data/user/0/com.tencent.mm/MicroMsg/2b124f32e3a78a7af00f5835662d5c2b/video/
#腾讯专清
/data/media/0/Android/data/com.tencent.ams/cache/
/data/media/0/Android/data/com.tencent.mobileqq/cache/
/data/media/0/Tencent/ams/
#酷安专清
/data/media/0/Android/data/com.coolapk.market/cache/
/data/media/0/Android/data/com.coolapk.market/files/TTCache/
#自定义清理
/data/media/0/Android/QQ微信小模块
/data/media/0/iFly/
/data/media/0/mfcache/tbs_download_lock_file0.txt
/data/media/0/Android/data/com.magicalstory.cleaner/cache/
/data/media/0/Android/data/bin.mt.plus/cache/
/data/media/0/Android/data/com.mfcloudcalculate.networkdisk/cache/
/data/media/0/DCIM/.thumbnails/
#哔哩哔哩缓存
/data/data/tv.danmaku.bili/code_cache/
/data/data/tv.danmaku.bili/files/res_cache/
/data/data/tv.danmaku.bili/app_blog_v3/cache/
/data/data/tv.danmaku.bili/databases/BiliGameDataCache.db
/data/data/tv.danmaku.bili/app_png_resource/png_cache/
/data/data/tv.danmaku.bili/app_blog_v3/cache/
#哔哩哔哩log日志文件
/data/data/tv.danmaku.bili/app_blog_v3/
#抖音缓存目录
/data/data/com.ss.android.ugc.aweme/code_cache/
/data/data/com.ss.android.ugc.aweme/awemeSplashCache/
/data/data/com.ss.android.ugc.aweme/app_sslcache/
/data/data/com.ss.android.ugc.aweme/app_webviewbytedance_com.ss.android.ugc.aweme/GPUCache/
/data/media/0/Android/data/com.ss.android.ugc.aweme/cache/
/data/data/com.ss.android.ugc.aweme/files/Pitaya/PACK/V2/PI/3/Library/addon_features/0.0.15/addon_features/utils/__pycache__/
/data/data/com.ss.android.ugc.aweme/files/Pitaya/PACK/V2/PI/3/Bridge/Bridge__3_3_26/rosetta/__pycache__/
/data/data/com.ss.android.ugc.aweme/cache/
#抖音临时文件
/data/data/com.ss.android.ugc.aweme/files/webview_bytedance/
#抖音log<日志>输出文件
/data/data/com.ss.android.ugc.aweme/files/logs/*
/data/data/com.ss.android.ugc.aweme/files/ALOG/*
#抖音下载的垃圾缓存文件
/data/data/com.ss.android.ugc.aweme/files/music/download/
#快手缓存
/data/data/com.smile.gifmaker/cache/
/data/data/com.smile.gifmaker/files/image_cache/
/data/data/com.smile.gifmaker/files/MetaDiskCache/
/data/data/com.smile.gifmaker/files/yoda_loading_cache/
#快手日志文件<占用巨大>
/data/data/com.smile.gifmaker/files/debuglog/
#Youtube缓存
/data/data/com.google.android.youtube/cache/
#Google 浏览器缓存目录
/data/data/com.android.chrome/cache/
#推特缓存
/data/user/0/com.twitter.android/cache/
#Nekogram
#1.略缩图
/data/user/0/tw.nekomimi.nekogram/files/*.jpg
#2.缓存
/data/media/0/Android/data/tw.nekomimi.nekogram/cache/
" > /data/media/0/Android/PrintX/清理垃圾/黑名单.conf
    }
    PrintX_Blacklist_PATH="/data/media/0/Android/PrintX/清理垃圾/黑名单.conf"
    local IFS=$'\n'
    qiule=""
    for bl in $(cat $PrintX_Blacklist_PATH | grep -v '#'); do
        qiule="$qiule"$'\n'"$bl"
    done
    PrintX_whilelist_PATH="/data/media/0/Android/PrintX/清理垃圾/白名单.conf"
    [ ! -f "${PrintX_whilelist_PATH}" ] && {
    echo "#白名单列表
#白名单，勿删！勿删！勿删！删了一切后果自负！
/data/
/data/*/
/data/adb/*
/data/adb/*/*
/data/media/0/
/data/media/0/Download/
/data/media/0/Android/
/data/media/0/Android/data/
/data/media/0/Android/media/
/data/media/0/Android/obb/
/data/media/0/DCIM/
/data/media/0/MIUI/
/data/media/0/Movies/
/data/media/0/Music/
/data/media/0/Pictures/
/storage/
/data/media/0/
/data/media/0/Download/
/data/media/0/Android/
/data/media/0/Android/data/
/data/media/0/Android/media/
/data/media/0/Android/obb/
/data/media/0/DCIM/
/data/media/0/MIUI/
/data/media/0/Movies/
/data/media/0/Music/
/data/media/0/Pictures/
/sdcard/
/sdcard/Download/
/sdcard/Android/
/sdcard/Android/data/
/sdcard/Android/media/
/sdcard/Android/obb/
/sdcard/DCIM/
/sdcard/MIUI/
/sdcard/Movies/
/sdcard/Music/
/sdcard/Pictures/
" > /data/media/0/Android/PrintX/清理垃圾/白名单.conf
}
    IFS=$'\n'
    printxxx=""
    for wt in $(cat $PrintX_whilelist_PATH | grep -v '#'); do
        printxxx="$printxxx"$'\n'"$wt"
    done

    function PrintX_direc() {
        local path=$1
        [[ -d "$path" ]] && {
            case $path in
                *'/.') continue ;;
                *'/./') continue ;;
                *'/..') continue ;;
                *'/../') continue ;;
            esac
            rm -rf "$path" && {
                let DIR++
                echo "$(date +"%Y-%m-%d %H:%M:%S") 删除文件夹 $path" >> /data/media/0/Android/PrintX/清理垃圾/Clear.log
            }
        }
        [[ -f "$path" ]] && {
            rm -rf "$path" && {
                let FILE++
                echo "$(date +"%Y-%m-%d %H:%M:%S") 删除文件 $path" >> /data/media/0/Android/PrintX/清理垃圾/Clear.log
            }
        }
    }
    white_list=()
    for wt in $(echo "$printxxx" | grep -v '*'); do
        white_list+=("$wt")
    done

    for PrintX_item in $(echo "$qiule" | grep -v '*'); do
        PrintX_skip=false
        for PrintX_WM in "${white_list[@]}"; do
            [[ "$PrintX_item" == "$PrintX_WM" ]] && {
                PrintX_skip=true
                break
            }
        done
        [[ "$PrintX_skip" = true ]] && echo "$(date +"%Y-%m-%d %H:%M:%S") 已跳过: $PrintX_item" >> /data/media/0/Android/PrintX/清理垃圾/Clear.log && continue

        PrintX_direc "$PrintX_item"
    done
    
    chmod -R 755 "/data/media/0/Android/PrintX/清理垃圾"
    source "$PrintX_Times"
    echo "DIRS=$((DIRS+DIR))" > "$PrintX_Times"
    echo "FILES=$((FILES+FILE))" >> "$PrintX_Times"
    sed -i "/^description=/c description=配置目录位于: /data/media/0/Android/PrintX/清理垃圾/                                     🌟已累计清理: $DIRS个文件夹 | $FILES个文件" "$Rubbish_Path/module.prop"                         

}

[ "${PrintX_Blacklist_check}" = true ] && { PrintX_Blacklist & } && [ "${PrintX_A}" = true ] && { PrintX_D "$PrintX_B" & }