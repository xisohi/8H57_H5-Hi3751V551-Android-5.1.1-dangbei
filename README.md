# 创维 8H57_H5（Hi3751V551 / Android 5.1.1）root 与第三方桌面方案

设备：192.168.1.250:5555，product `Sky_V551_64bit_Q3A_2layer`，model `8H57_H5`，device `Hi3751V551`，arm64-v8a，内核 3.18.16_s5（2022-11-10 编译），SELinux Disabled。

## 一、最终结果（已实测多次冷重启）

- 开机直接进当贝桌面 `com.dangbei.tvlauncher/.IndexActivity`。
- 遥控器主页键回到当贝，停留 20 秒以上未被守护拉回原厂。
- **当贝是系统应用**：`/system/app/Dangbei/Dangbei.apk`，包标志 `SYSTEM`，普通设置卸不掉、`pm uninstall` 返回 `DELETE_FAILED_INTERNAL_ERROR`。
- **不依赖U盘**：root 落地逻辑已固化进 `/system`，开机全程不读U盘，U盘可拔除。

> 说明：adb shell 本身仍是 shell（uid=2000），**没有**常驻 `su`；root 只存在于开机 boot-shell 那次执行上下文里。

## 二、固件锁定桌面的两条路径（已定位）

1. **开机首次进桌面**：框架按 `/system/vendor/ccos/etc/bootintent.xml`（软链 `bootintent.xml`）解析：
   - `customStart`：标记文件 `/data/ccos/customStart` 存在 + `persist.sys.custom.pkg/.cls` 非空（`persist.sys.*` 重启不被还原）。
   - `modelhome`：`persist.service.model.pkg/.cls` 非空且组件存在（`persist.service.*` 开机被清空/写回）。
   - 都不满足时回退 `general_config.xml` 的 `DEFAULT_HOMEPAGE`（只读后备）。
2. **遥控器主页键**：由 `com.tianci.system`（uid 1000）按 `persist.service.homepage.pkg/.cls` 显式拉起，**不看标准 HOME 解析**。
3. 开机约 20 秒，`SkyBootIntent.initGeneralConfig()` 发现 `DEFAULT_HOMEPAGE` 不含原 `homepage.pkg`，会把 `homepage.*` 写回原厂；`model.*` 被清空。

## 三、固化进 /system 的文件与机制

init 服务 `boot-shell /system/bin/hisi_boot_shell.sh`（`user root/group root/oneshot`，`dev.bootcomplete=1` 触发）以 root 执行入口脚本。本方案把落地逻辑全部放进 `/system`，不再 source U盘：

| 文件 | 作用 | 权限 |
|---|---|---|
| `/system/bin/hisi_boot_shell.sh` | 入口包装脚本，`source` 常驻 payload，结尾发 `bootShellFinished` 广播 | root:root 755 |
| `/system/bin/hisi_boot_shell.sh.orig` | 原厂入口脚本备份（回滚用） | root:root 644 |
| `/system/bin/hi_dangbei_payload.sh` | 常驻落地脚本：改配置、保系统应用、写属性、后台延时写回 | root:root 755 |
| `/system/etc/dangbei_base.apk` | 当贝 APK 底包，`/system/app/Dangbei` 被清时由 payload 自动恢复 | root:root 644 |
| `/system/app/Dangbei/Dangbei.apk` | 系统应用本体 | root:root 644 |

常驻 payload 每次开机做：
1. 备份两份 `general_config.xml` 为 `.bak`（仅首次），把 `DEFAULT_HOMEPAGE` 改为当贝。
2. 确保 `/system/app/Dangbei` 存在；若被清，从 `/system/etc/dangbei_base.apk` 恢复。
3. `touch /data/ccos/customStart`，写入 `persist.sys.custom.*`、`persist.service.homepage.*`、`persist.service.model.*`。
4. 后台子进程在 +15/30/50/80s 重复写 `persist.service.*`，覆盖固件约 20 秒的写回。
5. 全程写日志 `/data/log/boot_shell_root.log`。

被改的两份配置：
- `/system/pcfg/8H57_H5/config/general_config.xml`
- `/system/pcfg/8H57_H5/65/config/general_config.xml`

## 四、安装过程（一次性，当时借U盘 root 完成）

`hi_boot_shell_installer.sh` 由 U盘 boot-shell 以 root 执行，把常驻 payload、包装脚本、APK 底包搬进 `/system` 并备份原厂入口；之后重启即走 `/system` 路径，U盘不再参与。

## 五、保留条件与风险

- **U盘现在可以拔**：入口和 payload 都在 `/system`，开机不读U盘；U盘仅留作离线安装/恢复备份。
- 当贝已是系统应用，普通卸载/清理删不掉；`/system/etc/dangbei_base.apk` 是机内恢复副本。
- **OTA 升级 / 恢复出厂**仍可能清掉 `/system` 里的副本和 `/data` 改动；一旦发生，需借 U盘安装脚本重新固化。
- 原厂桌面 `com.tianci.movieplatform` 未禁用，仍在后台驻留（作为回退底座，不要禁）。
- 待机唤醒、HDMI 切回、长时稳定性本次未测。
- 建议拔U盘后再手动断电重启一次，确认无U盘也能正常进桌面。

## 六、回滚

1. 借 root 把 `/system/bin/hisi_boot_shell.sh.orig` 还原为 `/system/bin/hisi_boot_shell.sh`（或用 PC 备份 `备份_原厂配置\hisi_boot_shell.sh.orig`）。
2. 还原两份 `.bak` 配置（或用 PC 备份 `备份_原厂配置\` 里的两份 xml）。
3. 删除 `/system/app/Dangbei/`、`/system/etc/dangbei_base.apk`、`/system/bin/hi_dangbei_payload.sh`。
4. 删除 `/data/ccos/customStart`，清掉 `persist.sys.custom.*`、`persist.service.homepage.*`、`persist.service.model.*`，重启即回酷开桌面。

## 七、文件清单（PC 备份）

- `hi_dangbei_payload.sh`：常驻落地脚本（对应 `/system/bin/hi_dangbei_payload.sh`）。
- `hisi_boot_shell_wrapper.sh`：入口包装脚本（对应 `/system/bin/hisi_boot_shell.sh`）。
- `hi_boot_shell_installer.sh`：一次性安装脚本（借U盘把上面文件搬进 `/system`）。
- `hi_boot_shell_probe.sh`：纯 ASCII 探针，验证钩子是否以 root 执行。
- `备份_原厂配置\`：原厂 `hisi_boot_shell.sh.orig`、两份 `general_config.xml`。
- `备份_当贝APK\com.dangbei.tvlauncher-8.8.1.8.apk`：当贝底包（md5 `8ab05700b61e5abdfb6b4c294ef28865`）。

## 八、已装应用备查

- 当贝桌面：`com.dangbei.tvlauncher`（主 Activity `com.dangbei.tvlauncher.IndexActivity`）
- 原厂桌面：`com.tianci.movieplatform`；信号源界面：`com.tianci.tv`
- 当贝市场：`com.dangbeimarket`；影视：`com.github.tvbox.osc.xhystv`
- 白名单管家：`com.coocaa.guard`（把第三方包名加进固件安装器读取的名单；不在名单内的 App 安装/升级会被拦）
  - 来源：GitHub `xisohi/coocaa-App-InstalLimit`，Release `coocaa`（2023-10-01），直链 `https://github.com/xisohi/coocaa-App-InstalLimit/releases/download/coocaa/coocaa-App-InstalLimit.apk`
  - 4,014,298 字节，MD5 `05B3B643677097725271BB66C4B37EA1`，

## 九、两套白名单（勿混淆）

- **白名单管家**：`com.coocaa.guard` 维护，键名 `installer_whitelist`、`thirdapp_whitelist`、`sdialog_whitelist` 等；管 APK 能否装上/覆盖升级，加名单不需要 root。数据在 `/data`，恢复出厂/OTA/清数据会丢，需重装 guard 重新加回。
- **自启/后台白名单**：SkyRMService（`com.skyworth.android.skyRMService`）策略；管已装 App 能否自启、会不会被杀，与上面那套是两回事。
- 已固化成 `/system` 系统应用的当贝不受第三方安装白名单约束；其余普通第三方 App 安装/升级仍需在 guard 名单内。
