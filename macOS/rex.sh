#!/usr/bin/env bash

# Quit Rex before running this, or it may overwrite these settings.

# Custom themes are stored as JSON data. This replaces any existing custom themes.
defaults write com.superlogical.rex Workspace.customThemes -data "$(xxd -p "$DOTFILES/rex/themes.json" | tr -d '\n')"

defaults write com.superlogical.rex Workspace.activityGrouping -string priority
defaults write com.superlogical.rex Workspace.appIcon -string shell
defaults write com.superlogical.rex Workspace.appIconVisibility -string dockOnly
defaults write com.superlogical.rex Workspace.appearance -string dark
defaults write com.superlogical.rex Workspace.darkThemeID -string custom-3C67DEF0-3DF2-4F71-823A-A0B2908637A7
defaults write com.superlogical.rex Workspace.darkUsesExtendedThemePalette -bool false
defaults write com.superlogical.rex Workspace.inactivePaneFadeMode -string none
defaults write com.superlogical.rex Workspace.lightThemeID -string ivory-gallery
defaults write com.superlogical.rex Workspace.paneDensity -string comfortable
defaults write com.superlogical.rex Workspace.paneHeaderVisibility -string always
defaults write com.superlogical.rex Workspace.preservesWindowWidthOnSidebarToggle -bool true
defaults write com.superlogical.rex Workspace.showsActivePaneBorder -bool false
defaults write com.superlogical.rex Workspace.showsPaneHeaders -bool true
defaults write com.superlogical.rex Workspace.showsProgramActivityNotifications -bool false
defaults write com.superlogical.rex Workspace.sidebarPosition -string left
defaults write com.superlogical.rex Workspace.sidebarShowsActivity -bool false
defaults write com.superlogical.rex Workspace.sidebarShowsNavigation -bool true
defaults write com.superlogical.rex Workspace.sidebarTextPointSize -float 15
defaults write com.superlogical.rex Workspace.sidebarWidth -float 363
defaults write com.superlogical.rex Workspace.tabBarEdge -string top
defaults write com.superlogical.rex Workspace.tabIconColorMode -string always
defaults write com.superlogical.rex Workspace.tabIconCount -int 3
defaults write com.superlogical.rex Workspace.tabIconTintMode -string off
defaults write com.superlogical.rex Workspace.tabStyle -string vertical
defaults write com.superlogical.rex Workspace.tabsFillAvailableSpace -bool false
defaults write com.superlogical.rex Workspace.terminalCopyAnimation -bool false
defaults write com.superlogical.rex Workspace.terminalCopyOnSelect -bool true
defaults write com.superlogical.rex Workspace.terminalCursorStyleForced -bool true
defaults write com.superlogical.rex Workspace.terminalFontName -string "SF Mono"
defaults write com.superlogical.rex Workspace.terminalFontPointSize -float 18
defaults write com.superlogical.rex Workspace.terminalFontSmoothing -bool true
defaults write com.superlogical.rex Workspace.terminalUseThemePalette -bool false
defaults write com.superlogical.rex Workspace.terminalUsesDisplayP3 -bool true
defaults write com.superlogical.rex Workspace.usesStandardInactiveWindowPaneStyles -bool false
defaults write com.superlogical.rex rex.agents.names-sessions -bool true
