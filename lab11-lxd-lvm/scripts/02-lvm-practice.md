# LVM practice on loop devices

Two 1 GB files stand in for disks, so the server's real disk isn't touched. Check the device names `losetup` prints: here they were `/dev/loop7` and `/dev/loop8`.

## Create and mount a volume

```
truncate -s 1G ~/disk1.img ~/disk2.img
D1=$(sudo losetup -f --show ~/disk1.img)
D2=$(sudo losetup -f --show ~/disk2.img)
sudo pvcreate $D1 $D2
sudo vgcreate labvg $D1
sudo lvcreate -n data -L 800M labvg
sudo mkfs.ext4 /dev/labvg/data
sudo mkdir -p /mnt/data
sudo mount /dev/labvg/data /mnt/data
```

## Fill it, then extend it

```
sudo dd if=/dev/zero of=/mnt/data/fill bs=1M
sudo lvextend -r -L +800M /dev/labvg/data    # refused: not enough free extents
sudo vgextend labvg $D2
sudo lvextend -r -L +800M /dev/labvg/data    # -r grows the filesystem too
```

## Deleted file still held open

```
sleep 600 < /mnt/data/fill &
sudo rm /mnt/data/fill
df -h /mnt/data
sudo lsof +L1 /mnt/data
kill $!
```

## Run out of inodes

```
sudo bash -c 'cd /mnt/data; for i in $(seq 1 110000); do : > f$i || break; done'
df -h /mnt/data
df -i /mnt/data
```

## Clean up

```
sudo umount /mnt/data
sudo vgremove -y labvg
sudo pvremove $D1 $D2
sudo losetup -d $D1 $D2
rm ~/disk1.img ~/disk2.img
```
