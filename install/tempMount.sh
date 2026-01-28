#!/bin/bash

mountPoint='/tmp/tempMount'
read -p "Network Mount Address (i.e. //host/share): " mountAddress
read -p "Username: " username
mkdir -p $mountPoint
nix-shell -p cifs-utils --command "sudo mount.cifs -o sec=ntlmssp,username=$username $mountAddress $mountPoint" 
