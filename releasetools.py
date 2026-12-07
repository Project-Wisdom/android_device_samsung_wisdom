#!/usr/bin/env python3
#
# Copyright (C) 2026 The LineageOS Project
# SPDX-License-Identifier: Apache-2.0

import os

import common

DTB_PARTITION_SIZE = 8388608
DT_TABLE_MAGIC = b"\xd7\xb7\xab\x1e"


def _AddRawImage(info, filename, mount_point, max_size=None, magic=None,
                 required=False):
  img_path = os.path.join(info.input_tmp, "IMAGES", filename)
  if not os.path.exists(img_path):
    img_path = os.path.join(info.input_tmp, "RADIO", filename)
  if not os.path.exists(img_path):
    if required:
      raise common.ExternalError(
          "Missing required image %s in target_files" % filename)
    return

  img = common.File.FromLocalFile(filename, img_path)
  if not img.data:
    raise common.ExternalError("%s is empty" % filename)
  if magic is not None and not img.data.startswith(magic):
    raise common.ExternalError(
        "%s has unexpected magic %r (expected %r)" %
        (filename, img.data[:len(magic)], magic))
  if max_size is not None and len(img.data) > max_size:
    raise common.ExternalError(
        "%s size (%d) exceeds partition limit (%d)" %
        (filename, len(img.data), max_size))
  if mount_point == "/" + os.path.splitext(filename)[0]:
    common.CheckSize(img.data, filename, info.info_dict)
  common.ZipWriteStr(info.output_zip, filename, img.data)
  info.script.WriteRawImage(mount_point, filename)


def FullOTA_InstallEnd(info):
  _AddRawImage(info, "dtbo.img", "/dtbo",
               max_size=DTB_PARTITION_SIZE, magic=DT_TABLE_MAGIC)
  _AddRawImage(info, "dt.img", "/dtb",
               max_size=DTB_PARTITION_SIZE, magic=DT_TABLE_MAGIC,
               required=True)
