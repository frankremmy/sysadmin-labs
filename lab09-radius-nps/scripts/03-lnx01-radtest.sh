#!/usr/bin/env bash
# Lab 9, step 4 (LNX01): act as the switch and ask NPS about two users
sudo apt install -y freeradius-utils
radtest mark.galea '<test-password>' 10.10.10.20 0 '<shared-secret>'   # expect Access-Accept
radtest maria.borg '<test-password>' 10.10.10.20 0 '<shared-secret>'   # expect Access-Reject
