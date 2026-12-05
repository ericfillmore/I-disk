"""I disk 核心逻辑单元测试。"""

import unittest
from unittest.mock import MagicMock, patch

import udisk


class TestUDisk(unittest.TestCase):
    """测试磁盘解析、格式分类、卷名清洗与挂载逻辑。"""

    def test_format_bytes(self) -> None:
        self.assertEqual(udisk.format_bytes(0), "0 B")
        self.assertEqual(udisk.format_bytes(512), "512 B")
        self.assertEqual(udisk.format_bytes(1024), "1.0 KB")
        self.assertEqual(udisk.format_bytes(32 * 1024**3), "32.0 GB")

    def test_sanitize_volume_name(self) -> None:
        self.assertEqual(udisk.sanitize_volume_name("My USB/2026:1", "fallback"), "My USB_2026_1")
        self.assertEqual(udisk.sanitize_volume_name("..", "fallback"), "fallback")
        self.assertEqual(udisk.sanitize_volume_name("   ", "fallback"), "fallback")

    def test_extract_partition_ids_filters_efi_and_apfs_container(self) -> None:
        sample_plist = {
            "AllDisksAndPartitions": [
                {
                    "DeviceIdentifier": "disk4",
                    "Partitions": [
                        {"DeviceIdentifier": "disk4s1", "Content": "EFI"},
                        {"DeviceIdentifier": "disk4s2", "Content": "Microsoft Basic Data"},
                    ],
                },
                {
                    "DeviceIdentifier": "disk5",
                    "Partitions": [
                        {"DeviceIdentifier": "disk5s1", "Content": "EFI"},
                        {"DeviceIdentifier": "disk5s2", "Content": "Apple_APFS"},
                    ],
                    "APFSVolumes": [
                        {"DeviceIdentifier": "disk6s1"},
                    ],
                },
            ]
        }
        result = udisk.extract_partition_ids_from_list(sample_plist)
        self.assertEqual(result, [("disk4", "disk4s2"), ("disk5", "disk6s1")])

    def test_fs_category_classification(self) -> None:
        base = dict(
            parent_disk="disk4",
            device_node="/dev/disk4s1",
            volume_name="USB",
            size_bytes=1024,
            mount_point="",
            is_mounted=False,
            is_writable=False,
            protocol="USB",
            media_name="Flash",
        )
        exfat = udisk.PartitionInfo(identifier="disk4s1", fs_type="exfat", fs_display="ExFAT", content="Microsoft Basic Data", **base)
        ntfs = udisk.PartitionInfo(identifier="disk4s1", fs_type="ntfs", fs_display="Windows NT File System (NTFS)", content="Windows_NTFS", **base)
        ext4 = udisk.PartitionInfo(identifier="disk4s1", fs_type="", fs_display="Linux", content="Linux", **base)

        self.assertEqual(exfat.fs_category, "native_rw")
        self.assertEqual(ntfs.fs_category, "ntfs")
        self.assertEqual(ext4.fs_category, "linux_ext")

    @patch("udisk.open_in_finder")
    def test_mount_ntfs_fails_gracefully_without_driver(self, mock_open: MagicMock) -> None:
        part = udisk.PartitionInfo(
            identifier="disk4s1",
            parent_disk="disk4",
            device_node="/dev/disk4s1",
            volume_name="WinDisk",
            fs_type="ntfs",
            fs_display="NTFS",
            content="Windows_NTFS",
            size_bytes=64 * 1024**3,
            mount_point="/Volumes/WinDisk",
            is_mounted=True,
            is_writable=False,
            protocol="USB",
            media_name="USB Flash",
        )
        no_drivers = udisk.DriverStatus(
            has_fuse_t=False,
            has_macfuse=False,
            ntfs_3g_path=None,
            fuse_ext2_path=None,
            ext4fuse_path=None,
            brew_path="/opt/homebrew/bin/brew",
        )
        ok = udisk.mount_and_open_partition(part, no_drivers)
        self.assertFalse(ok)
        mock_open.assert_not_called()

    @patch("udisk.open_in_finder")
    @patch("udisk.choose_mount_point", return_value="/Volumes/WinDisk")
    @patch("udisk.unmount_device", return_value=True)
    @patch("udisk.subprocess.run")
    def test_mount_ntfs_with_ntfs3g_succeeds(
        self,
        mock_run: MagicMock,
        mock_unmount: MagicMock,
        mock_mp: MagicMock,
        mock_open: MagicMock,
    ) -> None:
        mock_run.return_value = MagicMock(returncode=0)
        part = udisk.PartitionInfo(
            identifier="disk4s1",
            parent_disk="disk4",
            device_node="/dev/disk4s1",
            volume_name="WinDisk",
            fs_type="ntfs",
            fs_display="NTFS",
            content="Windows_NTFS",
            size_bytes=64 * 1024**3,
            mount_point="/Volumes/WinDisk",
            is_mounted=True,
            is_writable=False,
            protocol="USB",
            media_name="USB Flash",
        )
        drivers = udisk.DriverStatus(
            has_fuse_t=True,
            has_macfuse=False,
            ntfs_3g_path="/opt/homebrew/bin/ntfs-3g",
            fuse_ext2_path=None,
            ext4fuse_path=None,
            brew_path="/opt/homebrew/bin/brew",
        )
        ok = udisk.mount_and_open_partition(part, drivers)
        self.assertTrue(ok)
        mock_unmount.assert_called_once_with("/dev/disk4s1", "/Volumes/WinDisk")
        mock_open.assert_called_once_with("/Volumes/WinDisk")


if __name__ == "__main__":
    unittest.main()
