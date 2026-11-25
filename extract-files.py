#!/usr/bin/env -S PYTHONPATH=../../../tools/extract-utils python3
#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

from os import path
from extract_utils.elf_parser import DT, SHT, ELFFile
from extract_utils.fixups_blob import (
    blob_fixup,
    blob_fixups_user_type,
)
from extract_utils.fixups_lib import (
    lib_fixups,
    lib_fixups_user_type,
)
from extract_utils.main import (
    ExtractUtils,
    ExtractUtilsModule,
)
from extract_utils.makefiles import (
    MakefilesCtx,
    ProductPackagesCtx,
)
from extract_utils.tools import android_root

camera_library_aliases = {
    'android.hardware.camera.provider@2.4-legacy.so': 'wisdom.camera.provider@2.4.so',
    'android.hardware.camera.provider@2.5-legacy.so': 'wisdom.camera.provider@2.5.so',
    'camera.device@1.0-impl.so': 'wisdom.camera@1.0-impl.so',
    'camera.device@3.2-impl.so': 'wisdom.camera@3.2-impl.so',
    'camera.device@3.3-impl.so': 'wisdom.camera@3.3-impl.so',
    'camera.device@3.4-impl.so': 'wisdom.camera@3.4-impl.so',
    'camera.device@3.5-impl.so': 'wisdom.camera@3.5-impl.so',
    'vendor.samsung.hardware.camera.provider@4.0.so': 'wisdom.camera.provider@4.0.so',
}

DT_SONAME = 14


def fix_camera_library_aliases(_ctx, file, file_path, *, tmp_dir=None):
    # Keep replacements within their original dynamic string slots. Growing
    # the string table with patchelf can relocate the Samsung ELF headers.
    with open(file_path, 'r+b') as blob:
        elf = ELFFile(blob)
        dynamic = next(elf.iter_sections(SHT.DYNAMIC))
        address, size, _ = elf.dynamic_section_strtab(dynamic)
        if address is None or size is None:
            raise ValueError(f'{file.dst}: missing ELF dynamic string table')
        start, _ = elf.address_to_offset(address, size)
        if start is None:
            raise ValueError(f'{file.dst}: invalid ELF dynamic string table')

        replacements = {}
        for entry in elf.iter_section_dyn(dynamic):
            if entry.d_tag not in (DT.NEEDED, DT_SONAME):
                continue
            if not 0 <= entry.d_val < size:
                raise ValueError(f'{file.dst}: invalid ELF library name offset')
            offset = start + entry.d_val
            end = elf.mm.find(b'\0', offset, start + size)
            if end < 0:
                raise ValueError(f'{file.dst}: unterminated ELF library name')
            old = elf.mm[offset:end].decode()
            if entry.d_tag == DT_SONAME:
                alias = None
                if file.basename in camera_library_aliases.values():
                    alias = file.basename
            else:
                alias = camera_library_aliases.get(old)
            if alias is None:
                continue
            encoded = alias.encode()
            if len(encoded) > end - offset:
                raise ValueError(f'{file.dst}: {alias} does not fit its ELF string slot')
            replacements[offset] = encoded.ljust(end - offset, b'\0')

        for offset, data in replacements.items():
            blob.seek(offset)
            blob.write(data)


camera_alias_paths = tuple(
    f'vendor/{abi}/{alias}'
    for abi in ('lib', 'lib64')
    for alias in camera_library_aliases.values()
)


blob_fixups: blob_fixups_user_type = {
    ('vendor/lib/libwvhidl.so', 'vendor/lib/mediadrm/libwvdrmengine.so'): blob_fixup()
        .add_needed('libcrypto_shim.so'),
    'vendor/lib/hw/audio.primary.exynos7904.so': blob_fixup()
        .add_needed('libshim_audioparams.so')
        .binary_regex_replace(b'str_parms_get_str', b'str_parms_get_mod'),
    'vendor/lib64/hw/hwcomposer.exynos7904.so': blob_fixup()
        .replace_needed('libutils.so', 'libutils-v32.so'),
    ('vendor/lib/libexynosgraphicbuffer.so', 'vendor/lib64/libexynosgraphicbuffer.so'): blob_fixup()
        .add_needed('libshim_graphicsmapper_legacy_lockasync.so'),
    ('vendor/lib/libsensorlistener.so', 'vendor/lib64/libsensorlistener.so'): blob_fixup()
        .add_needed('libshim_sensorndkbridge.so'),
    ('vendor/lib/libhifills.so', 'vendor/lib64/libhifills.so'): blob_fixup()
        .add_needed('libunwindstack.so'),
    (
        *camera_alias_paths,
        'vendor/bin/hw/vendor.samsung.hardware.camera.provider@4.0-service',
        'vendor/lib/hw/vendor.samsung.hardware.camera.provider@4.0-impl.so',
        'vendor/lib/vendor.samsung.hardware.camera.provider@4.0-legacy.so',
        'vendor/lib/vendor.samsung.hardware.camera.device@5.0-impl.so',
        'vendor/lib64/hw/vendor.samsung.hardware.camera.provider@4.0-impl.so',
        'vendor/lib64/vendor.samsung.hardware.camera.provider@4.0-legacy.so',
        'vendor/lib64/vendor.samsung.hardware.camera.device@5.0-impl.so',
    ): blob_fixup().call(fix_camera_library_aliases, need_tmp_dir=False),
    (
        'vendor/bin/hw/rild',
        'vendor/lib/libril-samsung.so',
        'vendor/lib64/libril-samsung.so',
        'vendor/lib64/libsec-ril.so',
        'vendor/lib64/libsec-ril-dsds.so',
    ): blob_fixup()
        .replace_needed('libril.so', 'libril-samsung.so'),
    (
        'vendor/lib/camera.device@3.2-impl.universal7904.so',
        'vendor/lib/camera.device@3.3-impl.universal7904.so',
        'vendor/lib/camera.device@3.4-impl.universal7904.so',
        'vendor/lib/camera.device@3.5-impl.universal7904.so',
    ): blob_fixup()
        .fix_soname(),
}


class PlatformExtractUtilsModule(ExtractUtilsModule):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.vendor_rel_path = 'vendor/samsung/wisdom/platform'
        self.vendor_path = path.join(android_root, self.vendor_rel_path)
        self.vendor_rro_path = path.join(self.vendor_path, 'rro_overlays')


def add_platform_inheritance(ctx: MakefilesCtx, packages_ctx: ProductPackagesCtx):
    ctx.product_mk_out.write(
        '$(call inherit-product, vendor/samsung/wisdom/platform/platform-vendor.mk)\n\n'
    )


wisdom_module = ExtractUtilsModule(
    'wisdom',
    'samsung',
    device_rel_path='device/samsung/wisdom',
    blob_fixups=blob_fixups,
    lib_fixups=lib_fixups,
    check_elf=False,
)
wisdom_module.proprietary_files[0].add_pre_makefile_generation_fn(add_platform_inheritance)

platform_module = PlatformExtractUtilsModule(
    'platform',
    'samsung',
    device_rel_path='device/samsung/wisdom',
    blob_fixups=blob_fixups,
    lib_fixups=lib_fixups,
    check_elf=False,
    skip_main_proprietary_file=True,
)
platform_module.add_proprietary_file('proprietary-files-platform.txt')

module = wisdom_module

if __name__ == '__main__':
    utils = ExtractUtils(wisdom_module, [platform_module])
    utils.run()
