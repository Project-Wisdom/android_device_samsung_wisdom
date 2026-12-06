/*
 * SPDX-FileCopyrightText: 2026 The LineageOS Project
 * SPDX-License-Identifier: Apache-2.0
 */

package org.lineageos.settings.spen;

import android.content.Context;
import android.os.Bundle;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.preference.ListPreference;
import androidx.preference.Preference;
import androidx.preference.SwitchPreferenceCompat;

import com.android.settingslib.widget.MainSwitchPreference;
import com.android.settingslib.widget.SettingsBasePreferenceFragment;

public class SPenSettingsFragment extends SettingsBasePreferenceFragment
        implements Preference.OnPreferenceChangeListener {

    private MainSwitchPreference mDigitizerSwitch;
    private SwitchPreferenceCompat mAotWakeSwitch;
    private SwitchPreferenceCompat mTouchBlockSwitch;
    private ListPreference mTouchBlockMsList;

    @Override
    public void onCreatePreferences(@Nullable Bundle savedInstanceState, @Nullable String rootKey) {
        getPreferenceManager().setStorageDeviceProtected();
        setPreferencesFromResource(R.xml.spen_settings, rootKey);

        mDigitizerSwitch = findPreference(SPenUtils.KEY_DIGITIZER_ENABLE);
        mAotWakeSwitch = findPreference(SPenUtils.KEY_AOT_WAKE);
        mTouchBlockSwitch = findPreference(SPenUtils.KEY_TOUCH_BLOCK_ENABLE);
        mTouchBlockMsList = findPreference(SPenUtils.KEY_TOUCH_BLOCK_MS);

        if (mDigitizerSwitch != null) {
            mDigitizerSwitch.setOnPreferenceChangeListener(this);
        }
        if (mAotWakeSwitch != null) {
            mAotWakeSwitch.setOnPreferenceChangeListener(this);
        }
        if (mTouchBlockSwitch != null) {
            mTouchBlockSwitch.setOnPreferenceChangeListener(this);
        }
        if (mTouchBlockMsList != null) {
            mTouchBlockMsList.setOnPreferenceChangeListener(this);
        }

        syncPreferencesFromHardware();
    }

    @Override
    public void onResume() {
        super.onResume();
        syncPreferencesFromHardware();
    }

    private void syncPreferencesFromHardware() {
        Context context = requireContext();

        boolean digitizerNodeExists = SPenUtils.nodeExists(SPenUtils.SYSFS_EPEN_DISABLE_MODE);
        Boolean liveDigitizer = SPenUtils.readDigitizerEnabled();
        boolean digitizerEnabled = liveDigitizer != null
                ? liveDigitizer
                : SPenUtils.isDigitizerEnabledPref(context);

        Boolean liveAot = SPenUtils.readAotWakeEnabled();
        boolean aotEnabled = liveAot != null
                ? liveAot
                : SPenUtils.isAotWakeEnabledPref(context);

        Boolean liveTouchBlock = SPenUtils.readTouchBlockEnabled();
        boolean touchBlockEnabled = liveTouchBlock != null
                ? liveTouchBlock
                : SPenUtils.isTouchBlockEnabledPref(context);

        Integer liveDelayMs = SPenUtils.readTouchBlockDelayMs();
        String delayStr = liveDelayMs != null
                ? String.valueOf(liveDelayMs)
                : SPenUtils.getTouchBlockMsPref(context);

        if (mDigitizerSwitch != null) {
            mDigitizerSwitch.setEnabled(digitizerNodeExists);
            mDigitizerSwitch.setChecked(digitizerEnabled);
        }
        if (mAotWakeSwitch != null) {
            mAotWakeSwitch.setChecked(aotEnabled);
        }
        if (mTouchBlockSwitch != null) {
            mTouchBlockSwitch.setChecked(touchBlockEnabled);
        }
        if (mTouchBlockMsList != null) {
            if (mTouchBlockMsList.findIndexOfValue(delayStr) >= 0) {
                mTouchBlockMsList.setValue(delayStr);
            }
            updateTouchBlockMsSummary(delayStr);
        }

        updateDependentStates(digitizerEnabled, touchBlockEnabled);
    }

    private void updateDependentStates(boolean digitizerEnabled, boolean touchBlockEnabled) {
        if (mAotWakeSwitch != null) {
            mAotWakeSwitch.setEnabled(
                    digitizerEnabled && SPenUtils.nodeExists(SPenUtils.SYSFS_EPEN_AOT_ENABLE));
        }
        boolean touchBlockNodeExists =
                SPenUtils.nodeExists(SPenUtils.SYSFS_TSP_PEN_TOUCH_BLOCK_ENABLE);
        if (mTouchBlockSwitch != null) {
            mTouchBlockSwitch.setEnabled(digitizerEnabled && touchBlockNodeExists);
        }
        if (mTouchBlockMsList != null) {
            mTouchBlockMsList.setEnabled(
                    digitizerEnabled
                            && touchBlockEnabled
                            && SPenUtils.nodeExists(SPenUtils.SYSFS_TSP_PEN_TOUCH_BLOCK_MS));
        }
    }

    private void updateTouchBlockMsSummary(String value) {
        if (mTouchBlockMsList == null) {
            return;
        }
        CharSequence label = null;
        int index = mTouchBlockMsList.findIndexOfValue(value);
        CharSequence[] entries = mTouchBlockMsList.getEntries();
        if (index >= 0 && entries != null && index < entries.length) {
            label = entries[index];
        } else if (value != null && !value.isEmpty()) {
            label = value + " ms";
        }
        if (label != null) {
            mTouchBlockMsList.setSummary(
                    getString(R.string.spen_touch_block_ms_summary_format, label));
        } else {
            mTouchBlockMsList.setSummary(R.string.spen_touch_block_ms_summary);
        }
    }

    @Override
    public boolean onPreferenceChange(@NonNull Preference preference, Object newValue) {
        String key = preference.getKey();
        if (SPenUtils.KEY_DIGITIZER_ENABLE.equals(key)) {
            boolean enabled = (Boolean) newValue;
            if (!SPenUtils.setDigitizerEnabled(enabled)) {
                return false;
            }
            if (enabled && SPenUtils.nodeExists(SPenUtils.SYSFS_EPEN_AOT_ENABLE)) {
                boolean aotEnabled = mAotWakeSwitch != null
                        ? mAotWakeSwitch.isChecked()
                        : SPenUtils.isAotWakeEnabledPref(requireContext());
                SPenUtils.setAotWakeEnabled(aotEnabled);
            }
            boolean touchBlockEnabled = mTouchBlockSwitch != null
                    ? mTouchBlockSwitch.isChecked()
                    : SPenUtils.isTouchBlockEnabledPref(requireContext());
            updateDependentStates(enabled, touchBlockEnabled);
            return true;
        } else if (SPenUtils.KEY_AOT_WAKE.equals(key)) {
            boolean enabled = (Boolean) newValue;
            return SPenUtils.setAotWakeEnabled(enabled);
        } else if (SPenUtils.KEY_TOUCH_BLOCK_ENABLE.equals(key)) {
            boolean enabled = (Boolean) newValue;
            if (!SPenUtils.setTouchBlockEnabled(enabled)) {
                return false;
            }
            boolean digitizerEnabled = mDigitizerSwitch != null
                    ? mDigitizerSwitch.isChecked()
                    : SPenUtils.isDigitizerEnabledPref(requireContext());
            updateDependentStates(digitizerEnabled, enabled);
            return true;
        } else if (SPenUtils.KEY_TOUCH_BLOCK_MS.equals(key)) {
            String rawValue = (String) newValue;
            int delayMs = SPenUtils.parseAndClampDelayMs(rawValue);
            if (!SPenUtils.setTouchBlockDelayMs(delayMs)) {
                return false;
            }
            updateTouchBlockMsSummary(String.valueOf(delayMs));
            return true;
        }
        return false;
    }
}
