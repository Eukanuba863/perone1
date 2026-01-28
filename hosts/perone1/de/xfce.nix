# This module applies system-wide settings for all users on this host
{ config, pkgs, lib, ... }:

{
  # Set system-wide XFCE power manager defaults via environment.etc
  # These will be applied as defaults for all users on aolt2
  # Users can still override these settings if desired
  environment.etc = {
    "xfce4/xfconf/xfce-perchannel-xml/xfce4-power-manager.xml" = {
      text = ''
        <?xml version="1.0" encoding="UTF-8"?>
        <channel name="xfce4-power-manager" version="1.0">
          <property name="xfce4-power-manager" type="empty">
            <property name="blank-on-ac" type="int" value="0"/>
            <property name="dpms-enabled" type="bool" value="false"/>
            <property name="dpms-on-ac-off" type="int" value="60"/>
            <property name="dpms-on-ac-sleep" type="int" value="60"/>
            <property name="inactivity-on-ac" type="int" value="0"/>
            <property name="inactivity-sleep-mode-on-ac" type="int" value="1"/>
            <property name="lock-screen-suspend-hibernate" type="bool" value="true"/>
            <property name="power-button-action" type="int" value="0"/>
            <property name="show-tray-icon" type="bool" value="false"/>
          </property>
        </channel>
      '';
      mode = "0644";
    };
  };
} 
