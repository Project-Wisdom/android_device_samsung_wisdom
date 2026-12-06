/*
 * SPDX-FileCopyrightText: 2026 The LineageOS Project
 * SPDX-License-Identifier: Apache-2.0
 */

package org.lineageos.settings.spen;

import android.content.Context;
import android.content.SharedPreferences;
import android.util.Log;

import androidx.annotation.Nullable;
import androidx.preference.PreferenceManager;

import java.io.BufferedReader;
import java.io.BufferedWriter;
import java.io.File;
import java.io.FileReader;
import java.io.FileWriter;
import java.io.IOException;

public final class SPenUtils {

    private static final String TAG = "SPenSettings";

    public static final String KEY_DIGITIZER_ENABLE = "spen_digitizer_enable";
    public static final String KEY_AOT_WAKE = "spen_aot_wake";
    public static final String KEY_TOUCH_BLOCK_ENABLE = "spen_touch_block_enable";
    public static final String KEY_TOUCH_BLOCK_MS = "spen_touch_block_ms";

    public static final boolean DEFAULT_DIGITIZER_ENABLE = true;
    public static final boolean DEFAULT_AOT_WAKE = true;
    public static final boolean DEFAULT_TOUCH_BLOCK_ENABLE = true;
    public static final String DEFAULT_TOUCH_BLOCK_MS = "400";

    private static final int MIN_TOUCH_BLOCK_MS = 0;
    private static final int MAX_TOUCH_BLOCK_MS = 2000;

    // Inverted polarity: "0" = digitizer enabled, "1" = digitizer disabled/powered off.
    public static final String SYSFS_EPEN_DISABLE_MODE =
            "/sys/class/sec/sec_epen/epen_disable_mode";
    public static final String SYSFS_EPEN_AOT_ENABLE =
            "/sys/class/sec/sec_epen/aot_enable";
    public static final String SYSFS_TSP_PEN_TOUCH_BLOCK_ENABLE =
            "/sys/class/sec/tsp/pen_touch_block_enable";
    public static final String SYSFS_TSP_PEN_TOUCH_BLOCK_MS =
            "/sys/class/sec/tsp/pen_touch_block_ms";

    // Guards against writing "1" twice on boot if LOCKED_BOOT_COMPLETED and BOOT_COMPLETED
    // both fire in the same process lifetime.
    private static volatile boolean sBootDigitizerDisableApplied = false;

    private SPenUtils() {
    }

    public static Context getDeviceContext(Context context) {
        return context.isDeviceProtectedStorage()
                ? context
                : context.createDeviceProtectedStorageContext();
    }

    public static SharedPreferences getPrefs(Context context) {
        return PreferenceManager.getDefaultSharedPreferences(getDeviceContext(context));
    }

    public static boolean isDigitizerEnabledPref(Context context) {
        return getPrefs(context).getBoolean(KEY_DIGITIZER_ENABLE, DEFAULT_DIGITIZER_ENABLE);
    }

    public static boolean isAotWakeEnabledPref(Context context) {
        return getPrefs(context).getBoolean(KEY_AOT_WAKE, DEFAULT_AOT_WAKE);
    }

    public static boolean isTouchBlockEnabledPref(Context context) {
        return getPrefs(context).getBoolean(KEY_TOUCH_BLOCK_ENABLE, DEFAULT_TOUCH_BLOCK_ENABLE);
    }

    public static String getTouchBlockMsPref(Context context) {
        String raw = getPrefs(context).getString(KEY_TOUCH_BLOCK_MS, DEFAULT_TOUCH_BLOCK_MS);
        return String.valueOf(parseAndClampDelayMs(raw));
    }

    public static int parseAndClampDelayMs(@Nullable String raw) {
        if (raw == null) {
            return Integer.parseInt(DEFAULT_TOUCH_BLOCK_MS);
        }
        try {
            int ms = Integer.parseInt(raw.trim());
            if (ms < MIN_TOUCH_BLOCK_MS) {
                return MIN_TOUCH_BLOCK_MS;
            }
            if (ms > MAX_TOUCH_BLOCK_MS) {
                return MAX_TOUCH_BLOCK_MS;
            }
            return ms;
        } catch (NumberFormatException e) {
            return Integer.parseInt(DEFAULT_TOUCH_BLOCK_MS);
        }
    }

    public static boolean nodeExists(String path) {
        return new File(path).exists();
    }

    @Nullable
    public static String readNode(String path) {
        try (BufferedReader reader = new BufferedReader(new FileReader(path))) {
            String line = reader.readLine();
            return line != null ? line.trim() : null;
        } catch (IOException | SecurityException e) {
            return null;
        }
    }

    public static boolean writeNode(String path, String value) {
        try (BufferedWriter writer = new BufferedWriter(new FileWriter(path))) {
            writer.write(value);
            writer.flush();
            return true;
        } catch (IOException | SecurityException e) {
            Log.e(TAG, "Failed to write '" + value + "' to " + path, e);
            return false;
        }
    }

    @Nullable
    public static Boolean readDigitizerEnabled() {
        String value = readNode(SYSFS_EPEN_DISABLE_MODE);
        if ("0".equals(value)) {
            return Boolean.TRUE;
        }
        if ("1".equals(value)) {
            return Boolean.FALSE;
        }
        return null;
    }

    public static boolean setDigitizerEnabled(boolean enabled) {
        // epen_disable_mode is inverted: 0 = enabled, 1 = disabled.
        String target = enabled ? "0" : "1";
        String current = readNode(SYSFS_EPEN_DISABLE_MODE);
        if (target.equals(current)) {
            sBootDigitizerDisableApplied = !enabled;
            return true;
        }
        boolean ok = writeNode(SYSFS_EPEN_DISABLE_MODE, target);
        if (ok) {
            sBootDigitizerDisableApplied = !enabled;
        }
        return ok;
    }

    @Nullable
    public static Boolean readAotWakeEnabled() {
        String value = readNode(SYSFS_EPEN_AOT_ENABLE);
        if ("1".equals(value)) {
            return Boolean.TRUE;
        }
        if ("0".equals(value)) {
            return Boolean.FALSE;
        }
        return null;
    }

    public static boolean setAotWakeEnabled(boolean enabled) {
        return writeNode(SYSFS_EPEN_AOT_ENABLE, enabled ? "1" : "0");
    }

    @Nullable
    public static Boolean readTouchBlockEnabled() {
        String value = readNode(SYSFS_TSP_PEN_TOUCH_BLOCK_ENABLE);
        if ("1".equals(value)) {
            return Boolean.TRUE;
        }
        if ("0".equals(value)) {
            return Boolean.FALSE;
        }
        return null;
    }

    public static boolean setTouchBlockEnabled(boolean enabled) {
        return writeNode(SYSFS_TSP_PEN_TOUCH_BLOCK_ENABLE, enabled ? "1" : "0");
    }

    @Nullable
    public static Integer readTouchBlockDelayMs() {
        String value = readNode(SYSFS_TSP_PEN_TOUCH_BLOCK_MS);
        if (value == null) {
            return null;
        }
        try {
            return Integer.parseInt(value);
        } catch (NumberFormatException e) {
            return null;
        }
    }

    public static boolean setTouchBlockDelayMs(int delayMs) {
        int clamped = Math.max(MIN_TOUCH_BLOCK_MS, Math.min(MAX_TOUCH_BLOCK_MS, delayMs));
        return writeNode(SYSFS_TSP_PEN_TOUCH_BLOCK_MS, String.valueOf(clamped));
    }

    public static void restoreAll(Context context) {
        boolean digitizerEnabled = isDigitizerEnabledPref(context);
        boolean aotWakeEnabled = isAotWakeEnabledPref(context);
        boolean touchBlockEnabled = isTouchBlockEnabledPref(context);
        int touchBlockMs = parseAndClampDelayMs(getTouchBlockMsPref(context));

        if (nodeExists(SYSFS_TSP_PEN_TOUCH_BLOCK_ENABLE)) {
            setTouchBlockEnabled(touchBlockEnabled);
        }
        if (nodeExists(SYSFS_TSP_PEN_TOUCH_BLOCK_MS)) {
            setTouchBlockDelayMs(touchBlockMs);
        }
        if (nodeExists(SYSFS_EPEN_AOT_ENABLE)) {
            setAotWakeEnabled(aotWakeEnabled);
        }
        if (nodeExists(SYSFS_EPEN_DISABLE_MODE)) {
            if (!digitizerEnabled) {
                if (!sBootDigitizerDisableApplied) {
                    setDigitizerEnabled(false);
                }
            } else {
                // Kernel boots with epen_disable_mode=0; only write "0" if sysfs reports disabled.
                Boolean liveEnabled = readDigitizerEnabled();
                if (Boolean.FALSE.equals(liveEnabled)) {
                    setDigitizerEnabled(true);
                }
            }
        }
    }
}
