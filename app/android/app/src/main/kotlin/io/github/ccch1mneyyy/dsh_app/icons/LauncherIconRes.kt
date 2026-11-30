package io.github.ccch1mneyyy.dsh_app.icons

import android.content.Context
import io.github.ccch1mneyyy.dsh_app.R

/**
 * 桌面图标 as the app's mipmap: the four launcher entries' icons ([LauncherIcons.mipmapOf]), for
 * the launch window (launch/LaunchScreen.kt) and the engine's ongoing notification
 * (runtime/DshService.kt) — everything that shows the icon the launcher entry shows.
 */
internal object LauncherIconRes {
    /** [variant]'s mipmap (雾蓝 for anything that is not one of the four). */
    fun of(variant: String): Int = when (variant) {
        LauncherIcons.NIGHT -> R.mipmap.ic_launcher_night
        LauncherIcons.FROST -> R.mipmap.ic_launcher_frost
        LauncherIcons.INK -> R.mipmap.ic_launcher_ink
        else -> R.mipmap.ic_launcher
    }

    /** The icon on the launcher now. */
    fun current(context: Context): Int = of(LauncherIconPlugin.current(context))
}
