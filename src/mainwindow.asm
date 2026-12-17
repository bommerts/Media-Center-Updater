; Window, controls, background jobs and notification area events.
; Only the UI thread owns win_* fields. Background jobs post results back to
; window_proc. Once the post succeeds, the receiver owns the payload.
include native.inc
include version.inc

; Private messages, in dispatch-table order.
WM_APP_RESULT                    EQU 8000h + 1
WM_APP_ACTIVITY                  EQU 8000h + 2
WM_APP_BUSY                      EQU 8000h + 3
WM_APP_SUMMARY                   EQU 8000h + 4
WM_APP_RUN_DONE                  EQU 8000h + 5
WM_APP_DISCOVERY                 EQU 8000h + 6
WM_APP_PULSARR_KEY               EQU 8000h + 7
WM_APP_UPDATE_CHECKED            EQU 8000h + 8
WM_APP_UPDATE_DOWNLOADED         EQU 8000h + 9
WM_APP_TRAY                      EQU 8000h + 10
WM_APP_SHOW                      EQU 8000h + 11
WM_APP_LAYOUT                    EQU 8000h + 12

; Control IDs shared by creation, keyboard navigation and WM_COMMAND.
ID_CHECK                         EQU 100
ID_INSTALL                       EQU 101
ID_TAB_UPDATES                   EQU 102
ID_TAB_SETTINGS                  EQU 103
ID_OPEN_LOGS                     EQU 104
ID_SCHEDULE_TOGGLE               EQU 105
ID_SCHEDULE_CHECK_NOW            EQU 106
ID_PULSARR_KEY                   EQU 107
ID_PULSARR_KEY_SHOW              EQU 108
ID_FIND_PULSARR_KEY              EQU 109
ID_THEME                         EQU 110
ID_TRAY                          EQU 111
ID_START_MINIMIZED               EQU 112
ID_STARTUP                       EQU 113
ID_APP_UPDATE_CHECK_TOGGLE       EQU 114
ID_APP_UPDATE_INSTALL_TOGGLE     EQU 115
ID_APP_UPDATE_CHECK              EQU 116
ID_APP_UPDATE_INSTALL            EQU 117
ID_RADARR_URL                    EQU 118
ID_RADARR_KEY                    EQU 119
ID_RADARR_KEY_SHOW               EQU 120
ID_SONARR_URL                    EQU 121
ID_SONARR_KEY                    EQU 122
ID_SONARR_KEY_SHOW               EQU 123
ID_FIND_KEYS                     EQU 124
ID_SAVE_CONNECTIONS              EQU 125
ID_ELEVATE                       EQU 126
ID_EXIT                          EQU 127
ID_TRAY_OPEN                     EQU 128
ID_TRAY_CHECK                    EQU 129
ID_TRAY_EXIT                     EQU 130

EXTERN app_description:PROC
EXTERN app_is_development:PROC
EXTERN app_name:PROC
EXTERN app_usage_description:PROC
EXTERN check_pulsarr_setup:PROC
EXTERN check_stack_cookie:PROC
EXTERN coordinator_begin:PROC
EXTERN coordinator_compute_next_run:PROC
EXTERN coordinator_execute:PROC
EXTERN coordinator_is_busy:PROC
EXTERN coordinator_schedule_due:PROC
EXTERN coordinator_schedule_finished:PROC
EXTERN copy_bytes:PROC
EXTERN discover_api_key:PROC
EXTERN discover_pulsarr_api_key:PROC
EXTERN dto_now:PROC
EXTERN fill_bytes:PROC
EXTERN interval_from_unit:PROC
EXTERN interval_unit_minutes:PROC
EXTERN is_administrator:PROC
EXTERN move_bytes:PROC
EXTERN probe_stack:PROC
EXTERN pulsarr_requires_api_key:PROC
EXTERN restart_elevated:PROC
EXTERN self_update_check:PROC
EXTERN self_update_download:PROC
EXTERN self_update_is_installed_copy:PROC
EXTERN self_update_may_install:PROC
EXTERN self_update_prepare:PROC
EXTERN settings_program:PROC
EXTERN startup_set:PROC
EXTERN startup_state:PROC
EXTERN store_log:PROC
EXTERN store_read_recent_activity:PROC
EXTERN store_save:PROC
EXTERN store_save_if_changed:PROC
EXTERN store_save_reviewed:PROC
EXTERN str_blank:PROC
EXTERN str_cat:PROC
EXTERN str_copy:PROC
EXTERN str_fmt:PROC
EXTERN str_trim:PROC
EXTERN time_format_local:PROC
EXTERN time_now:PROC
EXTERN tray_add:PROC
EXTERN tray_remove:PROC
EXTERN ui_add_tooltip:PROC
EXTERN ui_button:PROC
EXTERN ui_circle:PROC
EXTERN ui_combo:PROC
EXTERN ui_edit:PROC
EXTERN ui_init:PROC
EXTERN ui_label:PROC
EXTERN ui_line_height:PROC
EXTERN ui_logo:PROC
EXTERN ui_on_ctlcolor:PROC
EXTERN ui_on_draw_item:PROC
EXTERN ui_on_notify:PROC
EXTERN ui_px:PROC
EXTERN ui_refresh_controls:PROC
EXTERN ui_round_rect:PROC
EXTERN ui_set_dpi:PROC
EXTERN ui_set_selected:PROC
EXTERN ui_set_surface:PROC
EXTERN ui_set_text:PROC
EXTERN ui_set_theme:PROC
EXTERN ui_severity_icon:PROC
EXTERN ui_shutdown:PROC
EXTERN ui_spinner:PROC
EXTERN ui_spinner_set:PROC
EXTERN ui_stroke_brush:PROC
EXTERN ui_surface_brush:PROC
EXTERN ui_system_uses_dark:PROC
EXTERN ui_text_height:PROC
EXTERN ui_text_size:PROC
EXTERN ui_theme:PROC
EXTERN ui_theme_scrollbars:PROC
EXTERN wide_compare:PROC
EXTERN wide_icompare:PROC
EXTERN wide_length:PROC
EXTERN xalloc:PROC
EXTERN xfree:PROC
EXTERN xmalloc:PROC
EXTERN __imp_AppendMenuW:QWORD
EXTERN __imp_BeginDeferWindowPos:QWORD
EXTERN __imp_BeginPaint:QWORD
EXTERN __imp_BitBlt:QWORD
EXTERN __imp_ClientToScreen:QWORD
EXTERN __imp_CloseHandle:QWORD
EXTERN __imp_CreateCompatibleBitmap:QWORD
EXTERN __imp_CreateCompatibleDC:QWORD
EXTERN __imp_CreatePopupMenu:QWORD
EXTERN __imp_CreateThread:QWORD
EXTERN __imp_CreateWindowExW:QWORD
EXTERN __imp_DeferWindowPos:QWORD
EXTERN __imp_DefWindowProcW:QWORD
EXTERN __imp_DeleteDC:QWORD
EXTERN __imp_DeleteFileW:QWORD
EXTERN __imp_DeleteObject:QWORD
EXTERN __imp_DestroyMenu:QWORD
EXTERN __imp_DestroyWindow:QWORD
EXTERN __imp_DwmSetWindowAttribute:QWORD
EXTERN __imp_EnableWindow:QWORD
EXTERN __imp_EndDeferWindowPos:QWORD
EXTERN __imp_EndPaint:QWORD
EXTERN __imp_FillRect:QWORD
EXTERN __imp_GetClassNameW:QWORD
EXTERN __imp_GetClientRect:QWORD
EXTERN __imp_GetComboBoxInfo:QWORD
EXTERN __imp_GetCursorPos:QWORD
EXTERN __imp_GetDpiForWindow:QWORD
EXTERN __imp_GetFocus:QWORD
EXTERN __imp_GetLocaleInfoEx:QWORD
EXTERN __imp_GetMonitorInfoW:QWORD
EXTERN __imp_GetParent:QWORD
EXTERN __imp_GetScrollInfo:QWORD
EXTERN __imp_GetSystemMetrics:QWORD
EXTERN __imp_GetWindowLongPtrW:QWORD
EXTERN __imp_GetWindowLongW:QWORD
EXTERN __imp_GetWindowRect:QWORD
EXTERN __imp_GetWindowTextLengthW:QWORD
EXTERN __imp_GetWindowTextW:QWORD
EXTERN __imp_InvalidateRect:QWORD
EXTERN __imp_IsChild:QWORD
EXTERN __imp_IsDialogMessageW:QWORD
EXTERN __imp_IsIconic:QWORD
EXTERN __imp_IsWindowEnabled:QWORD
EXTERN __imp_KillTimer:QWORD
EXTERN __imp_LoadCursorW:QWORD
EXTERN __imp_LoadImageW:QWORD
EXTERN __imp_MapWindowPoints:QWORD
EXTERN __imp_MonitorFromWindow:QWORD
EXTERN __imp_MulDiv:QWORD
EXTERN __imp_OffsetRect:QWORD
EXTERN __imp_PostMessageW:QWORD
EXTERN __imp_PostQuitMessage:QWORD
EXTERN __imp_RegisterClassExW:QWORD
EXTERN __imp_RegisterWindowMessageW:QWORD
EXTERN __imp_ScrollWindowEx:QWORD
EXTERN __imp_SelectObject:QWORD
EXTERN __imp_SendMessageW:QWORD
EXTERN __imp_SetForegroundWindow:QWORD
EXTERN __imp_SetMenuDefaultItem:QWORD
EXTERN __imp_SetRect:QWORD
EXTERN __imp_SetScrollInfo:QWORD
EXTERN __imp_SetTimer:QWORD
EXTERN __imp_SetViewportOrgEx:QWORD
EXTERN __imp_SetWindowLongPtrW:QWORD
EXTERN __imp_SetWindowLongW:QWORD
EXTERN __imp_SetWindowPos:QWORD
EXTERN __imp_SetWindowTheme:QWORD
EXTERN __imp_SetWindowTextW:QWORD
EXTERN __imp_ShellExecuteW:QWORD
EXTERN __imp_ShowWindow:QWORD
EXTERN __imp_SystemParametersInfoW:QWORD
EXTERN __imp_TaskDialog:QWORD
EXTERN __imp_TrackPopupMenu:QWORD
EXTERN __imp_UpdateWindow:QWORD
EXTERN __imp_UnionRect:QWORD
EXTERN stack_cookie:QWORD

.const
align 8
s_taskbarcreated LABEL BYTE
    wide     "TaskbarCreated"
    dw       0
align 8
s_mediacenterupdaterwindow LABEL BYTE
    wide     "MediaCenterUpdaterWindow"
    dw       0
align 8
s_mediacenterupdaterpanel LABEL BYTE
    wide     "MediaCenterUpdaterPanel"
    dw       0
align 8
s_media_center_updater_app_version LABEL BYTE
    wide     "Media Center Updater "
    version_chars
    dw       0
align 8
s_media_center_updater LABEL BYTE
    wide     "Media Center Updater"
    dw       0
align 16
s_keep_your_media_services_up_to_date LABEL BYTE
    wide     "Keep your media services up to date."
    dw       0
align 8
s_check_for_updates LABEL BYTE
    wide     "Check for updates"
    dw       0
align 8
s_check_install LABEL BYTE
    wide     "Check & install"
    dw       0
align 8
s_updates LABEL BYTE
    wide     "Updates"
    dw       0
align 8
s_settings LABEL BYTE
    wide     "Settings"
    dw       0
align 8
s_schedule_is_off LABEL BYTE
    wide     "Schedule is off"
    dw       0
align 8
s_close_to_tray_is_on LABEL BYTE
    wide     "Close to tray is on"
    dw       0
align 16
s_check_versions_without_installing_updates LABEL BYTE
    wide     "Check versions without installing updates."
    dw       0
align 16
s_check_monitored_apps_and_install_updates_where LABEL BYTE
    wide     "Check monitored apps and install updates where Automatic install is enabled."
    dw       0
align 8
k_main_window_create_events LABEL BYTE
    dq       0
    dq       on_result
    dq       on_activity
    dq       on_busy
    dq       on_summary
align 8
s_review_your_settings LABEL BYTE
    wide     "Review your settings"
    dw       0
align 16
s_the_notification_area_icon_could_not_be_added_s LABEL BYTE
    wide     "The notification area icon could not be added, so closing the window exits the app."
    dw       0
align 8
s_notification_area_unavailable LABEL BYTE
    wide     "Notification area unavailable"
    dw       0
align 8
s_combobox LABEL BYTE
    wide     "ComboBox"
    dw       0
align 8
s_immersivecolorset LABEL BYTE
    wide     "ImmersiveColorSet"
    dw       0
align 8
s_system LABEL BYTE
    wide     "System"
    dw       0
align 8
s_latest_result LABEL BYTE
    wide     "Latest result"
    dw       0
align 8
s_working_on_your_applications LABEL BYTE
    wide     "Working on your applications"
    dw       0
align 8
s_open LABEL BYTE
    wide     "open"
    dw       0
align 8
s_log_folder_could_not_be_opened LABEL BYTE
    wide     "Log folder could not be opened"
    dw       0
align 4
s_empty LABEL BYTE
    db       2 dup(0)
align 16
s_address_changed_find_the_matching_key_again_or LABEL BYTE
    wide     "Address changed. Find the matching key again or enter the key for this address."
    dw       0
align 16
s_connection_details_saved_check_for_updates_to_t LABEL BYTE
    wide     "Connection details saved. Check for updates to test them."
    dw       0
align 16
s_check_for_updates_to_test_your_connections LABEL BYTE
    wide     "Check for updates to test your connections."
    dw       0
align 8
s_settings_saved LABEL BYTE
    wide     "Settings saved"
    dw       0
align 16
s_administrator_restart_could_not_complete LABEL BYTE
    wide     "Administrator restart could not complete"
    dw       0
align 4
s_d LABEL BYTE
    wide     "%d"
    dw       0
align 16
s_media_center_updater_is_checking_for_or_install LABEL BYTE
    wide     "Media Center Updater is checking for or installing a new version of itself. Try again in a moment."
    dw       0
align 8
s_please_wait LABEL BYTE
    wide     "Please wait"
    dw       0
align 16
s_turn_on_monitor_for_at_least_one_app_before_che LABEL BYTE
    wide     "Turn on Monitor for at least one app before checking for updates."
    dw       0
align 8
s_choose_an_application LABEL BYTE
    wide     "Choose an application"
    dw       0
align 16
s_windows_could_not_start_the_update_check_try_ag LABEL BYTE
    wide     "Windows could not start the update check. Try again."
    dw       0
align 8
s_check_could_not_start LABEL BYTE
    wide     "Check could not start"
    dw       0
align 8
s_hide LABEL BYTE
    wide     "Hide"
    dw       0
align 8
s_show LABEL BYTE
    wide     "Show"
    dw       0
align 16
s_looking_in_pulsarr_s_database_on_this_pc LABEL BYTE
    wide     "Looking in Pulsarr's database on this PC..."
    dw       0
align 16
s_windows_could_not_start_the_search_try_again LABEL BYTE
    wide     "Windows could not start the search. Try again."
    dw       0
align 16
s_media_center_updater_will_start_when_you_sign_i LABEL BYTE
    wide     "Media Center Updater will start when you sign in."
    dw       0
align 8
s_sign_in_startup_is_off LABEL BYTE
    wide     "Sign-in startup is off."
    dw       0
align 16
s_startup_setting_could_not_be_changed LABEL BYTE
    wide     "Startup setting could not be changed"
    dw       0
align 16
s_next_automatic_check_in_a_moment LABEL BYTE
    wide     "Next automatic check: in a moment."
    dw       0
align 8
s_h_mm_tt LABEL BYTE
    wide     "h:mm tt"
    dw       0
align 8
s_at LABEL BYTE
    wide     " at "
    dw       0
align 8
s_ddd_mmm_d LABEL BYTE
    wide     "ddd, MMM d"
    dw       0
align 8
s_next_automatic_check_s LABEL BYTE
    wide     "Next automatic check: %s"
    dw       0
align 16
s_automatic_checks_are_off_you_can_still_check_at LABEL BYTE
    wide     "Automatic checks are off. You can still check at any time."
    dw       0
align 8
s_open_download_page LABEL BYTE
    wide     "Open download page"
    dw       0
align 8
s_install_version_s LABEL BYTE
    wide     "Install version %s"
    dw       0
align 8
s_install_update LABEL BYTE
    wide     "Install update"
    dw       0
align 8
s_checking_for_a_new_version LABEL BYTE
    wide     "Checking for a new version..."
    dw       0
align 16
s_windows_could_not_start_the_update_operation_tr LABEL BYTE
    wide     "Windows could not start the update operation. Try again."
    dw       0
align 8
s_app_version LABEL BYTE
    version_chars
    dw       0
align 16
s_https_github_com_bommerts_media_center_updater LABEL BYTE
    wide     "https://github.com/bommerts/Media-Center-Updater/releases/latest"
    dw       0
align 16
s_open_https_github_com_bommerts_media_center_upd LABEL BYTE
    wide     "Open https://github.com/bommerts/Media-Center-Updater/releases/latest in your browser."
    dw       0
align 16
s_the_download_page_could_not_be_opened LABEL BYTE
    wide     "The download page could not be opened"
    dw       0
align 16
s_wait_for_the_current_check_or_installation_to_f LABEL BYTE
    wide     "Wait for the current check or installation to finish, then try again."
    dw       0
align 8
s_downloading_version_s LABEL BYTE
    wide     "Downloading version %s..."
    dw       0
align 8
save_preferences_themes LABEL BYTE
    dq       s_dark
    dq       s_light
    dq       s_system
align 8
s_dark LABEL BYTE
    wide     "Dark"
    dw       0
align 8
s_light LABEL BYTE
    wide     "Light"
    dw       0
align 8
s_preferences_saved LABEL BYTE
    wide     "Preferences saved."
    dw       0
align 8
s_could_not_save_preferences_s LABEL BYTE
    wide     "Could not save preferences: %s"
    dw       0
align 8
s_preferences_could_not_be_saved LABEL BYTE
    wide     "Preferences could not be saved"
    dw       0
align 16
s_wait_for_the_current_check_or_installation_to_f_2 LABEL BYTE
    wide     "Wait for the current check or installation to finish before exiting. You can minimize the app while it works."
    dw       0
align 8
s_an_update_operation_is_running LABEL BYTE
    wide     "An update operation is running"
    dw       0
align 16
s_your_settings_could_not_be_saved_choose_no_to_r LABEL BYTE
    wide     "Your settings could not be saved. Choose No to review them."
    dw       0
align 8
s_exit_without_saving_changes LABEL BYTE
    wide     "Exit without saving changes?"
    dw       0
align 16
s_scheduled_check_could_not_finish LABEL BYTE
    wide     "Scheduled check could not finish"
    dw       0
align 16
s_global_mediacenterupdater_install LABEL BYTE
    wide     "Global\MediaCenterUpdater.Install"
    dw       0
align 16
s_automatic_installation_canceled_the_update_is_s LABEL BYTE
    wide     "Automatic installation canceled. The update is still available."
    dw       0
align 16
s_automatic_installation_was_turned_off_no_setup LABEL BYTE
    wide     "Automatic installation was turned off. No setup program was started."
    dw       0
align 8
s_update_canceled LABEL BYTE
    wide     "Update canceled"
    dw       0
align 8
s_it_will_try_again_in_an_hour LABEL BYTE
    wide     " It will try again in an hour."
    dw       0
align 16
s_version_s_could_not_be_installed_s_s LABEL BYTE
    wide     "Version %s could not be installed. %s%s"
    dw       0
align 16
s_version_s_could_not_be_installed_s LABEL BYTE
    wide     "Version %s could not be installed. %s"
    dw       0
align 16
s_media_center_updater_could_not_update_itself LABEL BYTE
    wide     "Media Center Updater could not update itself"
    dw       0
align 8
s_not_detected LABEL BYTE
    wide     "Not detected"
    dw       0
align 8
s_installed_s_latest_s LABEL BYTE
    wide     "Installed: %s   "
    dw       8226
    wide     "   Latest: %s"
    dw       0
align 8
s_monitoring_off LABEL BYTE
    wide     "Monitoring off"
    dw       0
align 8
s_checking_for_updates LABEL BYTE
    wide     "Checking for updates"
    dw       0
align 8
s_up_to_date LABEL BYTE
    wide     "Up to date"
    dw       0
align 8
s_update_available LABEL BYTE
    wide     "Update available"
    dw       0
align 8
s_installing_update LABEL BYTE
    wide     "Installing update"
    dw       0
align 8
s_updated_successfully LABEL BYTE
    wide     "Updated successfully"
    dw       0
align 8
s_setup_needed LABEL BYTE
    wide     "Setup needed"
    dw       0
align 8
s_needs_attention LABEL BYTE
    wide     "Needs attention"
    dw       0
align 8
s_restart_required LABEL BYTE
    wide     "Restart required"
    dw       0
align 8
s_not_checked LABEL BYTE
    wide     "Not checked"
    dw       0
align 4
s_punctuation LABEL BYTE
    wide     ", "
    dw       0
align 8
s_mmm_d LABEL BYTE
    wide     "MMM d"
    dw       0
align 16
s_this_pc_meets_pulsarr_s_requirement LABEL BYTE
    wide     "This PC meets Pulsarr's requirement"
    dw       0
align 8
s_pulsarr_setup_needs_attention LABEL BYTE
    wide     "Pulsarr setup needs attention"
    dw       0
align 16
s_the_setup_check_or_saving_could_not_finish_any LABEL BYTE
    wide     "The setup check or saving could not finish. Any keys already shown have been kept. Try Find API keys again, or"
    wide     " use Save connections."
    dw       0
align 16
s_one_api_key_was_found_filled_in_and_saved_secur LABEL BYTE
    wide     "One API key was found, filled in, and saved securely. See each app's result."
    dw       0
align 16
s_d_api_keys_were_found_filled_in_and_saved_secur LABEL BYTE
    wide     "%d API keys were found, filled in, and saved securely."
    dw       0
align 16
s_search_finished_no_replacement_keys_were_found LABEL BYTE
    wide     "Search finished. No replacement keys were found. Any keys already entered have been kept."
    dw       0
align 16
s_setup_check_finished_any_saved_or_manually_ente LABEL BYTE
    wide     "Setup check finished. Any saved or manually entered keys have been kept. Use Find API keys again to refresh th"
    wide     "em."
    dw       0
align 16
s_s_your_latest_changes_were_kept_choose_find_api LABEL BYTE
    wide     "%s: Your latest changes were kept. Choose Find API keys again to search with the new details."
    dw       0
align 16
s_s_a_saved_key_is_already_filled_in_find_api_key LABEL BYTE
    wide     "%s: A saved key is already filled in. Find API keys again can refresh it from the app's settings."
    dw       0
align 8
s_s_s LABEL BYTE
    wide     "%s: %s"
    dw       0
align 16
s_your_latest_change_was_kept_choose_find_key_aga LABEL BYTE
    wide     "Your latest change was kept. Choose Find key again to replace it."
    dw       0
align 16
s_the_key_could_not_be_saved_try_find_key_again LABEL BYTE
    wide     "The key could not be saved. Try Find key again."
    dw       0
align 16
s_could_not_check_for_a_new_version_s_s LABEL BYTE
    wide     "Could not check for a new version. %s%s"
    dw       0
align 16
s_you_have_the_latest_version_s_checked_s LABEL BYTE
    wide     "You have the latest version (%s). Checked %s."
    dw       0
align 16
s_version_s_is_available_you_have_s LABEL BYTE
    wide     "Version %s is available. You have %s."
    dw       0
align 8
s_version_s_is_available LABEL BYTE
    wide     "Version %s is available."
    dw       0
align 16
s_version_s_is_ready_open_settings_and_choose_ins LABEL BYTE
    wide     "Version %s is ready. Open Settings and choose Install version %s under Auto-update."
    dw       0
align 16
s_version_s_is_ready_open_settings_and_choose_ope LABEL BYTE
    wide     "Version %s is ready. Open Settings and choose Open download page under Auto-update."
    dw       0
align 16
s_a_new_version_of_media_center_updater_is_availa LABEL BYTE
    wide     "A new version of Media Center Updater is available"
    dw       0
align 16
s_version_s_is_downloaded_it_will_install_after_t LABEL BYTE
    wide     "Version %s is downloaded. It will install after the current app updates finish."
    dw       0
align 16
s_installing_version_s_media_center_updater_will LABEL BYTE
    wide     "Installing version %s. Media Center Updater will close and reopen."
    dw       0
align 16
s_installing_version_s_media_center_updater_will_2 LABEL BYTE
    wide     "Installing version %s. Media Center Updater will close, show the setup progress, then reopen."
    dw       0
align 8
s_installing_version_s LABEL BYTE
    wide     "Installing version %s"
    dw       0
align 16
s_media_center_updater_will_close_in_a_moment_a_s LABEL BYTE
    wide     "Media Center Updater will close in a moment. A setup window shows the progress, and the app reopens when it is"
    wide     " done."
    dw       0
align 8
s_open_media_center_updater LABEL BYTE
    wide     "Open Media Center Updater"
    dw       0
align 8
s_check_for_updates_now LABEL BYTE
    wide     "Check for updates now"
    dw       0
align 8
s_exit LABEL BYTE
    wide     "Exit"
    dw       0
align 4
k_panel_proc_info LABEL BYTE
    dd       28
    dd       16
    dd       0
    dd       0
    dd       0
    dd       0
    dd       0
align 16
s_check_now_or_enable_a_schedule_in_settings_sche LABEL BYTE
    wide     "Check now, or enable a schedule in Settings. Scheduled runs install updates only for apps with Automatic insta"
    wide     "ll turned on."
    dw       0
align 8
s_ready_when_you_are LABEL BYTE
    wide     "Ready when you are"
    dw       0
align 8
s_your_applications LABEL BYTE
    wide     "Your applications"
    dw       0
align 8
s_ready_to_check_for_updates LABEL BYTE
    wide     "Ready to check for updates."
    dw       0
align 8
s_monitor LABEL BYTE
    wide     "Monitor"
    dw       0
align 8
s_monitor_s LABEL BYTE
    wide     "Monitor %s"
    dw       0
align 8
s_automatic_install LABEL BYTE
    wide     "Automatic install"
    dw       0
align 16
s_automatically_install_updates_for_s LABEL BYTE
    wide     "Automatically install updates for %s"
    dw       0
align 8
s_recent_activity LABEL BYTE
    wide     "Recent activity"
    dw       0
align 8
s_open_log_folder LABEL BYTE
    wide     "Open log folder"
    dw       0
align 16
s_your_checks_and_update_results_will_appear_here LABEL BYTE
    wide     "Your checks and update results will appear here."
    dw       0
align 8
create_settings_tab_themes LABEL BYTE
    dq       s_dark
    dq       s_light
    dq       s_use_windows_setting
align 8
s_use_windows_setting LABEL BYTE
    wide     "Use Windows setting"
    dw       0
align 8
s_make_it_run_your_way LABEL BYTE
    wide     "Make it run your way"
    dw       0
align 16
s_preferences_and_automatically_found_keys_save_t LABEL BYTE
    wide     "Preferences and automatically found keys save themselves. Use Save connections after entering details by hand."
    dw       0
align 8
s_scheduled_updates LABEL BYTE
    wide     "Scheduled updates"
    dw       0
align 16
s_check_monitored_apps_and_apply_their_automatic LABEL BYTE
    wide     "Check monitored apps and apply their automatic install preferences."
    dw       0
align 8
s_enable_scheduled_updates LABEL BYTE
    wide     "Enable scheduled updates"
    dw       0
align 8
s_check_now LABEL BYTE
    wide     "Check now"
    dw       0
align 16
s_the_app_must_be_running_for_scheduled_checks_mi LABEL BYTE
    wide     "The app must be running for scheduled checks. Missed checks run when it is next available. Updates may briefly"
    wide     " interrupt playback or downloads unless you turn on Wait while apps are in use below."
    dw       0
align 8
s_wait_while_apps_are_in_use LABEL BYTE
    wide     "Wait while apps are in use"
    dw       0
align 16
s_automatic_installs_skip_a_checked_app_while_it LABEL BYTE
    wide     "Automatic installs skip a checked app while it is busy and try again in about 30 minutes. Checking for updates"
    wide     " is not affected."
    dw       0
align 8
s_pulsarr_api_key LABEL BYTE
    wide     "Pulsarr API key"
    dw       0
align 16
s_pulsarr_requires_sign_in_so_the_updater_needs_a LABEL BYTE
    wide     "Pulsarr requires sign-in, so the updater needs a key to ask whether Pulsarr is syncing. Find key reads one fro"
    wide     "m Pulsarr on this PC."
    dw       0
align 8
s_find_key LABEL BYTE
    wide     "Find key"
    dw       0
align 16
s_appearance_background_behavior LABEL BYTE
    wide     "Appearance & background behavior"
    dw       0
align 8
s_color_mode LABEL BYTE
    wide     "Color mode"
    dw       0
align 16
s_keep_running_in_the_notification_area LABEL BYTE
    wide     "Keep running in the notification area"
    dw       0
align 8
s_minimize_and_close_to_tray LABEL BYTE
    wide     "Minimize and close to tray"
    dw       0
align 16
s_minimize_or_close_the_window_to_hide_it_right_c LABEL BYTE
    wide     "Minimize or close the window to hide it. Right-click the tray icon to exit."
    dw       0
align 8
s_start_in_the_notification_area LABEL BYTE
    wide     "Start in the notification area"
    dw       0
align 16
s_start_with_windows_when_i_sign_in LABEL BYTE
    wide     "Start with Windows when I sign in"
    dw       0
align 8
s_auto_update LABEL BYTE
    wide     "Auto-update"
    dw       0
align 16
s_keep_media_center_updater_itself_up_to_date_wit LABEL BYTE
    wide     "Keep Media Center Updater itself up to date with new versions from GitHub. Each download is checked against it"
    wide     "s published checksum before it runs."
    dw       0
align 16
s_auto_update_works_when_media_center_updater_was LABEL BYTE
    wide     "Auto-update works when Media Center Updater was installed with its setup program (MediaCenterUpdater-Setup.exe"
    wide     "). This copy can still check, then you can download the new version yourself."
    dw       0
align 8
s_only_for_installed_copies LABEL BYTE
    wide     "Only for installed copies"
    dw       0
align 8
s_check_for_new_versions LABEL BYTE
    wide     "Check for new versions"
    dw       0
align 16
s_check_for_new_versions_of_media_center_updater LABEL BYTE
    wide     "Check for new versions of Media Center Updater"
    dw       0
align 16
s_checks_when_the_app_starts_and_at_the_times_cho LABEL BYTE
    wide     "Checks when the app starts and at the times chosen below, and tells you when a new version is ready."
    dw       0
align 16
s_install_new_versions_automatically LABEL BYTE
    wide     "Install new versions automatically"
    dw       0
align 16
s_install_new_versions_of_media_center_updater_au LABEL BYTE
    wide     "Install new versions of Media Center Updater automatically"
    dw       0
align 16
s_waits_until_no_app_updates_are_running_then_ins LABEL BYTE
    wide     "Waits until no app updates are running, then installs and reopens the updater. Your settings are kept."
    dw       0
align 8
s_radarr_sonarr_connections LABEL BYTE
    wide     "Radarr & Sonarr connections"
    dw       0
align 16
s_an_api_key_is_like_a_password_that_lets_this_up LABEL BYTE
    wide     "An API key is like a password that lets this updater check Radarr or Sonarr and ask it to install updates. We "
    wide     "look for both keys on this PC when the updater opens and fill in any empty boxes. You usually do not need to e"
    wide     "nter them yourself."
    dw       0
align 16
s_if_a_key_is_missing_or_has_changed_choose_find LABEL BYTE
    wide     "If a key is missing or has changed, choose Find API keys again. Found keys are filled in and saved securely fo"
    wide     "r your Windows account. If we cannot find a key, you can copy it from that app's Settings "
    dw       8594
    wide     " General "
    dw       8594
    wide     " Security page. Plex and SABnzbd do not need a key. If Pulsarr needs one, it appears under Wait while apps are"
    wide     " in use."
    dw       0
align 8
s_radarr_url LABEL BYTE
    wide     "Radarr URL"
    dw       0
align 8
s_http_localhost_7878 LABEL BYTE
    wide     "http://localhost:7878"
    dw       0
align 8
s_radarr_api_key LABEL BYTE
    wide     "Radarr API key"
    dw       0
align 8
s_looking_for_radarr_s_key LABEL BYTE
    wide     "Looking for Radarr's key..."
    dw       0
align 8
s_sonarr_url LABEL BYTE
    wide     "Sonarr URL"
    dw       0
align 8
s_http_localhost_8989 LABEL BYTE
    wide     "http://localhost:8989"
    dw       0
align 8
s_sonarr_api_key LABEL BYTE
    wide     "Sonarr API key"
    dw       0
align 8
s_looking_for_sonarr_s_key LABEL BYTE
    wide     "Looking for Sonarr's key..."
    dw       0
align 8
s_find_api_keys_again LABEL BYTE
    wide     "Find API keys again"
    dw       0
align 8
s_save_connections LABEL BYTE
    wide     "Save connections"
    dw       0
align 8
s_pulsarr_installation LABEL BYTE
    wide     "Pulsarr installation"
    dw       0
align 16
s_for_automatic_updates_pulsarr_needs_its_windows LABEL BYTE
    wide     "For automatic updates, Pulsarr needs its Windows installer and Windows service. A service is a background prog"
    wide     "ram that Windows manages, so the installer can stop Pulsarr, update it, and start it again. We check the insta"
    wide     "llation on this PC below; you do not need to reinstall Pulsarr if it already meets this requirement."
    dw       0
align 16
s_checking_whether_this_pc_already_has_the_suppor LABEL BYTE
    wide     "Checking whether this PC already has the supported setup..."
    dw       0
align 16
s_checking_pulsarr_s_installation LABEL BYTE
    wide     "Checking Pulsarr's installation"
    dw       0
align 16
s_installing_windows_apps_and_enabling_sign_in_st LABEL BYTE
    wide     "Installing Windows apps and enabling sign-in startup may require administrator access."
    dw       0
align 8
s_administrator_access LABEL BYTE
    wide     "Administrator access"
    dw       0
align 8
s_restart_as_administrator LABEL BYTE
    wide     "Restart as administrator"
    dw       0
align 8
s_exit_media_center_updater LABEL BYTE
    wide     "Exit Media Center Updater"
    dw       0
align 8
s_version_app_version LABEL BYTE
    wide     "Version "
    version_chars
    dw       0
align 16
s_run_a_scheduled_check_now_check_monitored_apps LABEL BYTE
    wide     "Run a scheduled check now: check monitored apps and install updates where Automatic install is on. The next sc"
    wide     "heduled check is not changed."
    dw       0
align 16
s_read_an_api_key_from_pulsarr_s_database_on_this LABEL BYTE
    wide     "Read an API key from Pulsarr's database on this PC. Nothing in Pulsarr is changed."
    dw       0
align 16
s_read_radarr_sonarr_and_pulsarr_s_settings_on_th LABEL BYTE
    wide     "Read Radarr, Sonarr, and Pulsarr's settings on this PC again. Replace keys only when a matching key is found."
    dw       0
align 8
create_timing_modes LABEL BYTE
    dq       s_at_regular_intervals
    dq       s_at_a_set_time
align 8
s_at_regular_intervals LABEL BYTE
    wide     "At regular intervals"
    dw       0
align 8
s_at_a_set_time LABEL BYTE
    wide     "At a set time"
    dw       0
align 8
create_timing_units LABEL BYTE
    dq       s_minutes
    dq       s_hours
    dq       s_days
align 8
s_minutes LABEL BYTE
    wide     "Minutes"
    dw       0
align 8
s_hours LABEL BYTE
    wide     "Hours"
    dw       0
align 8
s_days LABEL BYTE
    wide     "Days"
    dw       0
align 8
s_when_to_check LABEL BYTE
    wide     "When to check"
    dw       0
align 8
s_time_between_checks LABEL BYTE
    wide     "Time between checks"
    dw       0
align 4
s_punctuation_2 LABEL BYTE
    dw       8722, 0
align 4
s_punctuation_3 LABEL BYTE
    wide     "+"
    dw       0
align 8
s_local_time LABEL BYTE
    wide     "Local time"
    dw       0
align 4
s_am LABEL BYTE
    wide     "AM"
    dw       0
align 4
s_pm LABEL BYTE
    wide     "PM"
    dw       0
align 8
s_d_s LABEL BYTE
    wide     "%d %s"
    dw       0
align 8
s_02d LABEL BYTE
    wide     ":%02d"
    dw       0
align 8
s_on_these_days LABEL BYTE
    wide     "On these days"
    dw       0
align 8
s_day_d LABEL BYTE
    wide     "Day %d"
    dw       0
align 8
s_you_have_version_app_version LABEL BYTE
    wide     "You have version "
    version_chars
    wide     "."
    dw       0
align 8
s_last_checked LABEL BYTE
    wide     " Last checked "
    dw       0
align 4
s_dot LABEL BYTE
    wide     "."
    dw       0
align 16
s_development_copy_checks_only_including_schedule LABEL BYTE
    wide     "Development copy. Checks only, including scheduled runs."
    dw       0
align 16
s_closing_the_window_exits_the_app LABEL BYTE
    wide     "Closing the window exits the app"
    dw       0
align 8
s_d_of_d_monitored LABEL BYTE
    wide     "%d of %d monitored"
    dw       0
align 16
s_schedule_is_off_you_can_check_for_updates_at_an LABEL BYTE
    wide     "Schedule is off. You can check for updates at any time."
    dw       0
align 8
s_next_scheduled_check_s LABEL BYTE
    wide     "Next scheduled check: %s"
    dw       0
align 8
s_scheduled_checks_are_enabled LABEL BYTE
    wide     "Scheduled checks are enabled."
    dw       0
align 8
s_update_check_in_progress LABEL BYTE
    wide     "Update check in progress"
    dw       0
align 16
s_looking_in_this_pc_s_application_settings LABEL BYTE
    wide     "Looking in this PC's application settings..."
    dw       0
align 4
table_state_color LABEL BYTE
    dd       0F48143h
    dd       649D24h
    dd       1F8CD2h
    dd       0F48143h
    dd       649D24h
    dd       808080h
    dd       1F8CD2h
    dd       4B4BDBh
    dd       1F8CD2h
align 8
table_state_label LABEL BYTE
    dq       s_checking_for_updates
    dq       s_up_to_date
    dq       s_update_available
    dq       s_installing_update
    dq       s_updated_successfully
    dq       s_not_detected
    dq       s_setup_needed
    dq       s_needs_attention
    dq       s_restart_required

.data?
align 16
win_instance                            dq ?
win_window                              dq ?
win_icon_large                          dq ?
win_icon_small                          dq ?
win_settings                            dq ?
win_store                               dq ?
win_coordinator                         dq ?
win_tray                                db 24 dup(?)
win_taskbar_created                     dd ?
win_initializing                        db ?
win_exiting                             db ?
win_dialog_open                         db ?
win_retrieving_keys                     db ?
win_hidden_to_tray                      db ?
win_layout_pending                      db ?
win_pulsarr_needs_key                   dw ?
win_tab                                 dd ?
win_has_app_update                      db ?
win_app_update_busy                     db ?
win_app_update_checked                  db ?
win_install_in_tray                     db ?
win_install_automatic                   db ?
win_install_canceled                    db ?
win_app_update                          db 4522 dup(?)
win_next_app_update_attempt             dq ?
win_installer_path                      db 2048 dup(?)
win_title                               dq ?
win_subtitle                            dq ?
win_busy_ring                           dq ?
win_check                               dq ?
win_install                             dq ?
win_tabs                                db 16 dup(?)
win_next_run_text                       dq ?
win_background_text                     dq ?
win_panels                              db 20544 dup(?)
win_summary                             db 32 dup(?)
win_apps_title                          dq ?
win_monitored_text                      dq ?
win_activity_title                      dq ?
win_open_logs                           dq ?
win_empty_activity                      dq ?
win_rows                                db 12680 dup(?)
win_activity_rows                       db 720 dup(?)
win_activity_count                      dq ?
win_settings_title                      dq ?
win_settings_intro                      dq ?
win_schedule_title                      dq ?
win_schedule_description                dq ?
win_schedule_toggle                     dq ?
win_schedule_detail                     dq ?
win_schedule_check_now                  dq ?
win_schedule_note                       dq ?
win_schedule_timing                     db 152 dup(?)
win_app_update_timing                   db 152 dup(?)
win_first_day                           dq ?
win_usage_title                         dq ?
win_usage_description                   dq ?
win_pulsarr_key_title                   dq ?
win_pulsarr_key_description             dq ?
win_pulsarr_key                         dq ?
win_pulsarr_key_show                    dq ?
win_find_pulsarr_key                    dq ?
win_pulsarr_key_status                  dq ?
win_appearance_title                    dq ?
win_theme_label                         dq ?
win_theme                               dq ?
win_tray_label                          dq ?
win_tray_toggle                         dq ?
win_tray_note                           dq ?
win_start_minimized                     dq ?
win_startup                             dq ?
win_app_update_title                    dq ?
win_app_update_description              dq ?
win_app_update_check_label              dq ?
win_app_update_check_toggle             dq ?
win_app_update_check_note               dq ?
win_app_update_install_label            dq ?
win_app_update_install_toggle           dq ?
win_app_update_install_note             dq ?
win_app_update_next                     dq ?
win_app_update_check                    dq ?
win_app_update_install                  dq ?
win_app_update_ring                     dq ?
win_app_update_status                   dq ?
win_app_update_unavailable              db 32 dup(?)
win_connections_title                   dq ?
win_connections_intro                   dq ?
win_connections_help                    dq ?
win_radarr_url_label                    dq ?
win_radarr_url                          dq ?
win_radarr_key_label                    dq ?
win_radarr_key                          dq ?
win_radarr_key_show                     dq ?
win_radarr_key_status                   dq ?
win_sonarr_url_label                    dq ?
win_sonarr_url                          dq ?
win_sonarr_key_label                    dq ?
win_sonarr_key                          dq ?
win_sonarr_key_show                     dq ?
win_sonarr_key_status                   dq ?
win_find_keys                           dq ?
win_save_connections                    dq ?
win_key_search_ring                     dq ?
win_key_search_status                   dq ?
win_pulsarr_title                       dq ?
win_pulsarr_description                 dq ?
win_pulsarr_setup                       db 32 dup(?)
win_administrator                       db 32 dup(?)
win_elevate                             dq ?
win_settings_status                     dq ?
win_exit_button                         dq ?
win_version_text                        dq ?
win_batch                               dq ?

.code

; main_window_create(HINSTANCE instance, AppSettings *settings, SettingsStore *store, Coordinator
; *coordinator, bool start_in_tray, int show_command) -> bool
main_window_create PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 344
    movaps   xmmword ptr [rsp + 320], xmm6
    .savexmm128 xmm6, 320
    .endprolog
    mov      rbx, r9
    mov      rdi, r8
    mov      rsi, rdx
    mov      r14, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 312], rax
    mov      qword ptr [win_instance], rcx
    mov      qword ptr [win_settings], rdx
    mov      qword ptr [win_store], r8
    mov      qword ptr [win_coordinator], r9
    mov      byte ptr [win_initializing], 1
    ; The first automatic check for a new version waits a minute so it doesn't compete with startup work.
    call     time_now
    add      rax, 600000000
    mov      qword ptr [win_next_app_update_attempt], rax
    lea      rcx, [s_taskbarcreated]
    call     qword ptr [__imp_RegisterWindowMessageW]
    mov      dword ptr [win_taskbar_created], eax
    mov      r15, qword ptr [__imp_GetSystemMetrics]
    mov      ecx, 12
    call     r15
    mov      ebp, eax
    mov      ecx, 11
    call     r15
    mov      r13d, 32768
    mov      dword ptr [rsp + 40], r13d
    mov      dword ptr [rsp + 32], ebp
    mov      r12, qword ptr [__imp_LoadImageW]
    mov      edx, 1
    mov      rcx, r14
    mov      r8d, 1
    mov      r9d, eax
    call     r12
    mov      qword ptr [win_icon_large], rax
    mov      ecx, 50
    call     r15
    mov      ebp, eax
    mov      ecx, 49
    call     r15
    mov      dword ptr [rsp + 40], r13d
    mov      dword ptr [rsp + 32], ebp
    mov      edx, 1
    mov      rcx, r14
    mov      r8d, 1
    mov      r9d, eax
    call     r12
    mov      qword ptr [win_icon_small], rax
    xorps    xmm6, xmm6
    lea      r12, [rsp + 224]
    movaps   xmmword ptr [r12], xmm6
    movaps   xmmword ptr [r12 + 16], xmm6
    movaps   xmmword ptr [r12 + 48], xmm6
    movaps   xmmword ptr [r12 + 32], xmm6
    mov      ebp, 80
    mov      dword ptr [r12], ebp
    lea      rax, [window_proc]
    mov      qword ptr [r12 + 8], rax
    mov      qword ptr [r12 + 24], r14
    mov      r13, qword ptr [__imp_LoadCursorW]
    xor      r15d, r15d
    mov      edx, 32512
    xor      ecx, ecx
    call     r13
    mov      qword ptr [r12 + 40], rax
    mov      rax, qword ptr [win_icon_large]
    mov      qword ptr [r12 + 32], rax
    mov      rax, qword ptr [win_icon_small]
    mov      qword ptr [r12 + 72], rax
    lea      rax, [s_mediacenterupdaterwindow]
    mov      qword ptr [r12 + 64], rax
    movaps   xmmword ptr [rsp + 144], xmm6
    movaps   xmmword ptr [rsp + 160], xmm6
    movaps   xmmword ptr [rsp + 208], xmm6
    movaps   xmmword ptr [rsp + 192], xmm6
    movaps   xmmword ptr [rsp + 176], xmm6
    mov      dword ptr [rsp + 144], ebp
    lea      rax, [panel_proc]
    mov      qword ptr [rsp + 152], rax
    mov      qword ptr [rsp + 168], r14
    mov      edx, 32512
    xor      ecx, ecx
    call     r13
    mov      qword ptr [rsp + 184], rax
    lea      rax, [s_mediacenterupdaterpanel]
    mov      qword ptr [rsp + 208], rax
    mov      rcx, r12
    call     qword ptr [__imp_RegisterClassExW]
    test     ax, ax
    je       L_branch
    lea      rcx, [rsp + 144]
    call     qword ptr [__imp_RegisterClassExW]
    test     ax, ax
    je       L_test_registerclassexw_window
    call     ui_init
    mov      rdx, qword ptr [rsp + 288]
    mov      qword ptr [rsp + 80], r14
    xorps    xmm0, xmm0
    movups   xmmword ptr [rsp + 64], xmm0
    mov      eax, -2147483648
    mov      dword ptr [rsp + 40], eax
    mov      dword ptr [rsp + 32], eax
    mov      qword ptr [rsp + 88], 0
    mov      dword ptr [rsp + 56], 900
    mov      dword ptr [rsp + 48], 1180
    lea      r8, [s_media_center_updater_app_version]
    mov      ecx, 65536
    mov      r9d, 47120384
    call     qword ptr [__imp_CreateWindowExW]
    mov      qword ptr [win_window], rax
    xor      r15d, r15d
    test     rax, rax
    je       L_branch
    mov      rcx, rax
    call     qword ptr [__imp_GetDpiForWindow]
    mov      ecx, eax
    call     ui_set_dpi
    mov      rcx, qword ptr [win_window]
    mov      dword ptr [rsp + 32], r15d
    lea      rdx, [s_media_center_updater]
    mov      r8d, 6
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [win_title], rax
    mov      rcx, qword ptr [win_window]
    mov      dword ptr [rsp + 32], r15d
    lea      rdx, [s_keep_your_media_services_up_to_date]
    xor      r8d, r8d
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_subtitle], rax
    mov      rcx, qword ptr [win_window]
    xor      edx, edx
    call     ui_spinner
    mov      qword ptr [win_busy_ring], rax
    mov      rcx, qword ptr [win_window]
    mov      dword ptr [rsp + 32], r15d
    lea      r8, [s_check_for_updates]
    mov      edx, ID_CHECK
    xor      r9d, r9d
    call     ui_button
    mov      qword ptr [win_check], rax
    mov      rcx, qword ptr [win_window]
    mov      dword ptr [rsp + 32], r15d
    lea      r8, [s_check_install]
    mov      edx, ID_INSTALL
    mov      r9d, 1
    call     ui_button
    mov      qword ptr [win_install], rax
    mov      rcx, qword ptr [win_window]
    mov      dword ptr [rsp + 32], r15d
    lea      r8, [s_updates]
    mov      edx, ID_TAB_UPDATES
    mov      r9d, 4
    call     ui_button
    mov      qword ptr [win_tabs], rax
    mov      rcx, qword ptr [win_window]
    mov      dword ptr [rsp + 32], r15d
    lea      r8, [s_settings]
    mov      edx, ID_TAB_SETTINGS
    mov      r9d, 4
    call     ui_button
    mov      qword ptr [win_tabs+8], rax
    mov      rax, qword ptr [win_window]
    mov      rdx, qword ptr [rsp + 208]
    mov      qword ptr [rsp + 88], r15
    mov      qword ptr [rsp + 80], r14
    mov      qword ptr [rsp + 72], r15
    mov      qword ptr [rsp + 64], rax
    mov      dword ptr [rsp + 56], r15d
    mov      dword ptr [rsp + 48], r15d
    mov      dword ptr [rsp + 40], r15d
    mov      dword ptr [rsp + 32], r15d
    mov      r13, qword ptr [__imp_CreateWindowExW]
    mov      ecx, 65536
    xor      r8d, r8d
    mov      r9d, 52200000h
    call     r13
    mov      r12, rax
    mov      rbp, qword ptr [__imp_SetWindowLongPtrW]
    mov      rcx, rax
    mov      edx, -21
    xor      r8d, r8d
    call     rbp
    mov      qword ptr [win_panels], r12
    mov      rax, qword ptr [win_window]
    mov      rdx, qword ptr [rsp + 208]
    mov      qword ptr [rsp + 88], r15
    mov      qword ptr [rsp + 80], r14
    mov      qword ptr [rsp + 72], r15
    mov      qword ptr [rsp + 64], rax
    mov      dword ptr [rsp + 56], r15d
    mov      dword ptr [rsp + 48], r15d
    mov      dword ptr [rsp + 40], r15d
    mov      dword ptr [rsp + 32], r15d
    mov      ecx, 65536
    xor      r8d, r8d
    mov      r9d, 42200000h
    call     r13
    mov      r14, rax
    mov      r8d, 1
    mov      rcx, rax
    mov      edx, -21
    call     rbp
    mov      qword ptr [win_panels+10272], r14
    ; Theme controls as they are created. Avoid a second pass over both tabs.
    call     apply_theme
    mov      rcx, qword ptr [win_panels]
    call     create_updates_tab
    mov      rcx, qword ptr [win_panels+10272]
    call     create_settings_tab
    mov      rcx, qword ptr [win_window]
    mov      dword ptr [rsp + 32], r15d
    lea      rdx, [s_schedule_is_off]
    mov      r8d, 2
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_next_run_text], rax
    mov      rcx, qword ptr [win_window]
    mov      dword ptr [rsp + 32], r15d
    lea      rdx, [s_close_to_tray_is_on]
    mov      r8d, 2
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_background_text], rax
    mov      rcx, qword ptr [win_check]
    lea      rdx, [s_check_versions_without_installing_updates]
    call     ui_add_tooltip
    mov      rcx, qword ptr [win_install]
    lea      rdx, [s_check_monitored_apps_and_install_updates_where]
    call     ui_add_tooltip
    mov      rcx, qword ptr [win_tabs]
    mov      dl, 1
    call     ui_set_selected
    call     load_controls
    mov      rax, qword ptr [k_main_window_create_events+32]
    mov      qword ptr [rbx + 80], rax
    movups   xmm0, xmmword ptr [k_main_window_create_events+16]
    movups   xmmword ptr [rbx + 64], xmm0
    movups   xmm0, xmmword ptr [k_main_window_create_events]
    movups   xmmword ptr [rbx + 48], xmm0
    call     refresh_preferences
    ; All inputs now exist. Let discovery run while the UI thread sizes and
    ; paints the window. Its result is posted back through the message loop.
    xor      ecx, ecx
    call     refresh_detected_setup
    cmp      word ptr [rdi + 2048], 0
    je       L_do_MonitorFromWindow
    add      rdi, 2048
    lea      rcx, [s_review_your_settings]
    mov      rdx, rdi
    mov      r8d, 2
    call     show_summary
L_do_MonitorFromWindow:
    ; Size the window for the display it opened on, without spilling off a small screen.
    xorps    xmm0, xmm0
    lea      rdi, [rsp + 104]
    movups   xmmword ptr [rdi + 20], xmm0
    movups   xmmword ptr [rdi + 4], xmm0
    mov      dword ptr [rdi + 36], 0
    mov      dword ptr [rdi], 40
    mov      rcx, qword ptr [win_window]
    mov      edx, 2
    call     qword ptr [__imp_MonitorFromWindow]
    mov      rcx, rax
    mov      rdx, rdi
    call     qword ptr [__imp_GetMonitorInfoW]
    mov      ebx, dword ptr [rdi + 28]
    mov      ebp, dword ptr [rdi + 32]
    sub      ebx, dword ptr [rdi + 20]
    sub      ebp, dword ptr [rdi + 24]
    mov      ecx, 1180
    call     ui_px
    mov      edi, ebx
    cmp      eax, ebx
    jge      L_do_ui_px
    mov      ecx, 1180
    call     ui_px
    mov      edi, eax
L_do_ui_px:
    mov      ecx, 900
    call     ui_px
    mov      ecx, eax
    mov      eax, ebp
    cmp      ecx, ebp
    jge      L_next
    mov      ecx, 900
    call     ui_px
L_next:
    sub      ebp, eax
    mov      r9d, ebp
    shr      r9d, 31
    add      r9d, ebp
    sar      r9d, 1
    add      r9d, dword ptr [rsp + 128]
    sub      ebx, edi
    mov      r8d, ebx
    shr      r8d, 31
    add      r8d, ebx
    sar      r8d, 1
    add      r8d, dword ptr [rsp + 124]
    mov      rcx, qword ptr [win_window]
    mov      dword ptr [rsp + 40], eax
    mov      dword ptr [rsp + 32], edi
    mov      dword ptr [rsp + 48], 20
    xor      edi, edi
    xor      edx, edx
    call     qword ptr [__imp_SetWindowPos]
    mov      byte ptr [win_initializing], dil
    mov      byte ptr [win_layout_pending], dil
    call     layout_window
    mov      al, 1
    mov      byte ptr [win_panels+10288], al
    mov      byte ptr [win_panels+16], al
    mov      ecx, dword ptr [win_tab]
    call     layout_panel
    mov      r8, qword ptr [win_icon_small]
    mov      rdx, qword ptr [win_window]
    lea      rcx, [win_tray]
    mov      r9d, WM_APP_TRAY
    call     tray_add
    test     al, al
    je       L_do_show_summary
    cmp      byte ptr [rsi + 36], 1
    jne      L_do_ShowWindow
    cmp      byte ptr [rsp + 448], 0
    jne      L_test_tray_settings_minimize_t
    cmp      byte ptr [rsi + 37], 0
    je       L_do_ShowWindow
L_test_tray_settings_minimize_t:
    mov      byte ptr [win_hidden_to_tray], 1
    jmp      L_do_SetTimer
L_test_registerclassexw_window:
    xor      r15d, r15d
    jmp      L_branch
L_do_show_summary:
    lea      rcx, [s_notification_area_unavailable]
    lea      rdx, [s_the_notification_area_icon_could_not_be_added_s]
    mov      r8d, 2
    call     show_summary
L_do_ShowWindow:
    mov      eax, dword ptr [rsp + 456]
    cmp      eax, 7
    mov      ecx, 1
    mov      edx, eax
    cmove    edx, ecx
    cmp      eax, 2
    cmove    edx, ecx
    mov      rcx, qword ptr [win_window]
    call     qword ptr [__imp_ShowWindow]
    mov      rcx, qword ptr [win_window]
    call     qword ptr [__imp_UpdateWindow]
L_do_SetTimer:
    mov      rcx, qword ptr [win_window]
    mov      edx, 1
    mov      r8d, 30000
    xor      r9d, r9d
    call     qword ptr [__imp_SetTimer]
    mov      r15b, 1
L_branch:
    mov      rax, qword ptr [rsp + 312]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, r15d
    movaps   xmm6, xmmword ptr [rsp + 320]
    add      rsp, 344
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 312]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
main_window_create ENDP

; window_proc(HWND window, UINT message, WPARAM wparam, LPARAM lparam) -> LRESULT CALLBACK
window_proc PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 80
    .endprolog
    mov      r14, r8
    mov      r15d, edx
    mov      rbx, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 72], rax
    mov      eax, dword ptr [win_taskbar_created]
    cmp      edx, eax
    sete     cl
    test     eax, eax
    setne    al
    mov      r8, qword ptr [win_tray+8]
    test     r8, r8
    setne    dl
    and      dl, al
    and      dl, cl
    cmp      dl, 1
    jne      L_branch_2
    ; Explorer restarted, so the notification area icon has to be added again.
    mov      byte ptr [win_tray+20], 0
    lea      rcx, [win_tray]
    mov      rdx, rbx
    mov      r9d, WM_APP_TRAY
    call     tray_add
L_next:
    xor      edi, edi
L_branch:
    mov      rax, qword ptr [rsp + 72]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      rax, rdi
    add      rsp, 80
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
L_branch_2:
    mov      rsi, r9
    cmp      r15d, 311
    jg       L_branch_3
    cmp      r15d, 35
    jg       L_branch_4
    lea      eax, [r15 - 15]
    cmp      eax, 11
    ja       L_branch_5
    mov      edi, 1
    lea      rcx, [window_proc_dispatch]
    movsxd   rax, dword ptr [rcx + 4*rax]
    add      rax, rcx
    jmp      rax
L_do_paint_window:
    call     paint_window
    jmp      L_next
L_branch_3:
    lea      eax, [r15 - WM_APP_RESULT]
    cmp      eax, 11
    ja       L_do_ui_set_dpi
    lea      rcx, [window_proc_dispatch_1]
    movsxd   rax, dword ptr [rcx + 4*rax]
    add      rax, rcx
    jmp      rax
L_do_apply_result:
    cmp      byte ptr [win_exiting], 0
    jne      L_do_xfree
    mov      rcx, rsi
    call     apply_result
    jmp      L_do_xfree
L_branch_4:
    cmp      r15d, 274
    jle      L_do_on_command
    lea      eax, [r15 - 307]
    cmp      eax, 3
    jb       L_return_ui_on_ctlcolor_message_hdc_wparam_hwnd
    cmp      r15d, 275
    jne      L_do_DefWindowProcW
    cmp      r14, 2
    je       L_do_KillTimer
    cmp      r14, 1
    jne      L_next
    call     schedule_tick
    jmp      L_next
L_do_on_command:
    cmp      r15d, 36
    je       L_do_ui_px
    cmp      r15d, 78
    je       L_do_ui_on_notify
    cmp      r15d, 273
    jne      L_do_DefWindowProcW
    mov      edx, r14d
    shr      edx, 16
    movzx    ecx, r14w
    mov      r8, rsi
    call     on_command
    jmp      L_next
L_do_ui_set_dpi:
    cmp      r15d, 312
    je       L_return_ui_on_ctlcolor_message_hdc_wparam_hwnd
    cmp      r15d, 736
    jne      L_do_DefWindowProcW
    shr      r14d, 16
    mov      ecx, r14d
    call     ui_set_dpi
    mov      rcx, rbx
    call     ui_refresh_controls
    mov      eax, dword ptr [rsi + 12]
    mov      r8d, dword ptr [rsi]
    mov      r9d, dword ptr [rsi + 4]
    sub      eax, r9d
    mov      ecx, dword ptr [rsi + 8]
    sub      ecx, r8d
    mov      dword ptr [rsp + 40], eax
    mov      dword ptr [rsp + 32], ecx
    mov      dword ptr [rsp + 48], 20
    xor      edi, edi
    mov      rcx, rbx
    xor      edx, edx
    call     qword ptr [__imp_SetWindowPos]
    call     layout_all
    jmp      L_branch
L_return_ui_on_ctlcolor_message_hdc_wparam_hwnd:
    mov      rax, qword ptr [rsp + 72]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      ecx, r15d
    mov      rdx, r14
    mov      r8, rsi
    add      rsp, 80
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    jmp      ui_on_ctlcolor
L_branch_5:
    cmp      r15d, 2
    je       L_set_w_exiting
    cmp      r15d, 5
    jne      L_do_DefWindowProcW
    cmp      r14, 1
    jne      L_do_layout_all_2
    cmp      byte ptr [win_exiting], 0
    jne      L_next
    mov      rax, qword ptr [win_settings]
    cmp      byte ptr [rax + 36], 1
    jne      L_next
    call     hide_to_tray
    jmp      L_next
L_do_coordinator_is_busy:
    mov      rcx, qword ptr [win_coordinator]
    call     coordinator_is_busy
    ; Windows is signing out or shutting down: keep what was typed, then let it go.
    test     al, al
    jne      L_branch
    cmp      byte ptr [win_exiting], 0
    jne      L_branch
    mov      cl, 1
    xor      edx, edx
    call     save_preferences
    jmp      L_branch
L_do_on_close:
    call     on_close
    jmp      L_next
L_do_wide_compare:
    test     rsi, rsi
    je       L_next
    lea      rdx, [s_immersivecolorset]
    mov      rcx, rsi
    call     wide_compare
    test     eax, eax
    jne      L_next
    mov      rcx, qword ptr [win_settings]
    add      rcx, 4
    lea      rdx, [s_system]
    call     wide_compare
    test     eax, eax
    jne      L_next
    call     apply_theme
    jmp      L_next
L_do_layout_all:
    cmp      byte ptr [win_layout_pending], 1
    jne      L_next
    call     layout_all
    jmp      L_next
L_do_coordinator_schedule_finished:
    cmp      byte ptr [win_exiting], 0
    jne      L_next
    test     rsi, rsi
    je       sync_busy
    mov      rcx, qword ptr [win_coordinator]
    mov      edx, r14d
    call     coordinator_schedule_finished
    call     refresh_schedule_text
    jmp      sync_busy
busy_notification:
    cmp      byte ptr [win_exiting], 0
    jne      L_next
sync_busy:
    mov      rcx, qword ptr [win_coordinator]
    call     coordinator_is_busy
    ; Completion and the coordinator notification can describe the same
    ; transition. Every row is editable exactly when the UI is idle.
    cmp      al, byte ptr [win_rows + 8]
    jne      L_next
    mov      ecx, eax
    call     set_busy
    jmp      L_next
L_do_show_summary:
    cmp      byte ptr [win_exiting], 0
    jne      L_do_xfree
    test     r14, r14
    lea      rax, [s_working_on_your_applications]
    lea      rcx, [s_latest_result]
    cmove    rcx, rax
    mov      rdx, rsi
    xor      r8d, r8d
    call     show_summary
    jmp      L_do_xfree
L_do_update_check_finished:
    cmp      byte ptr [win_exiting], 0
    jne      L_do_xfree
    mov      rcx, rsi
    call     update_check_finished
    jmp      L_do_xfree
L_do_add_activity:
    cmp      byte ptr [win_exiting], 0
    jne      L_do_xfree
    mov      rcx, rsi
    call     add_activity
    jmp      L_do_xfree
L_do_ui_on_notify:
    lea      rdx, [rsp + 64]
    mov      rcx, rsi
    call     ui_on_notify
    test     al, al
    je       L_do_DefWindowProcW
    mov      rdi, qword ptr [rsp + 64]
    jmp      L_branch
L_do_DefWindowProcW:
    mov      rcx, rbx
    mov      edx, r15d
    mov      r8, r14
    mov      r9, rsi
    call     qword ptr [__imp_DefWindowProcW]
    mov      rdi, rax
    jmp      L_branch
L_do_discovery_finished:
    cmp      byte ptr [win_exiting], 0
    jne      L_branch_6
    mov      rcx, rsi
    call     discovery_finished
L_branch_6:
    xor      edi, edi
    mov      r8d, 30148
    jmp      L_do_fill_bytes
L_do_pulsarr_key_finished:
    cmp      byte ptr [win_exiting], 0
    jne      L_next_2
    mov      rcx, rsi
    call     pulsarr_key_finished
L_next_2:
    xor      edi, edi
    mov      r8d, 6450
L_do_fill_bytes:
    mov      rcx, rsi
    xor      edx, edx
    call     fill_bytes
    mov      rcx, rsi
    call     xfree
    jmp      L_branch
L_test_loword_lparam:
    ; NIN_SELECT is a single left click; NIN_KEYSELECT is Enter or Space on the icon.
    movzx    eax, si
    lea      ecx, [rax - 1024]
    cmp      ecx, 2
    jae      L_do_show_tray_menu
L_do_show_window:
    call     show_window
    jmp      L_next
L_do_update_download_finished:
    cmp      byte ptr [win_exiting], 0
    jne      L_do_xfree
    mov      rcx, rsi
    call     update_download_finished
L_do_xfree:
    mov      rcx, rsi
    call     xfree
    jmp      L_next
L_do_ui_px:
    mov      ecx, 860
    call     ui_px
    mov      dword ptr [rsi + 24], eax
    mov      ecx, 560
    call     ui_px
    mov      dword ptr [rsi + 28], eax
    jmp      L_next
L_set_w_exiting:
    mov      byte ptr [win_exiting], 1
    mov      rsi, qword ptr [__imp_KillTimer]
    mov      edx, 1
    mov      rcx, rbx
    call     rsi
    mov      edx, 2
    mov      rcx, rbx
    call     rsi
    lea      rcx, [win_tray]
    call     tray_remove
    xor      edi, edi
    xor      ecx, ecx
    call     qword ptr [__imp_PostQuitMessage]
    jmp      L_branch
L_do_show_tray_menu:
    cmp      eax, 123
    jne      L_next
    call     show_tray_menu
    jmp      L_next
L_do_layout_all_2:
    xor      edi, edi
    cmp      qword ptr [win_title], 0
    je       L_branch
    cmp      byte ptr [win_initializing], 0
    jne      L_branch
    call     layout_all
    ; Windows only repaints the newly uncovered part after a resize, which would leave the footer line behind at
    ; its earlier height.
    xor      edi, edi
    mov      rcx, rbx
    xor      edx, edx
    xor      r8d, r8d
    call     qword ptr [__imp_InvalidateRect]
    jmp      L_branch
L_do_KillTimer:
    mov      edx, 2
    mov      rcx, rbx
    call     qword ptr [__imp_KillTimer]
    cmp      byte ptr [win_exiting], 0
    jne      L_next
    call     start_app_installer
    jmp      L_next
L_cookie_error:
    mov      rcx, qword ptr [rsp + 72]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
    align 4
window_proc_dispatch LABEL DWORD
    dd       L_do_paint_window-window_proc_dispatch
    dd       L_do_on_close-window_proc_dispatch
    dd       L_do_coordinator_is_busy-window_proc_dispatch
    dd       L_do_DefWindowProcW-window_proc_dispatch
    dd       L_do_DefWindowProcW-window_proc_dispatch
    dd       L_branch-window_proc_dispatch
    dd       L_do_DefWindowProcW-window_proc_dispatch
    dd       L_do_DefWindowProcW-window_proc_dispatch
    dd       L_do_DefWindowProcW-window_proc_dispatch
    dd       L_do_DefWindowProcW-window_proc_dispatch
    dd       L_do_DefWindowProcW-window_proc_dispatch
    dd       L_do_wide_compare-window_proc_dispatch
    align 4
window_proc_dispatch_1 LABEL DWORD
    dd       L_do_apply_result-window_proc_dispatch_1
    dd       L_do_add_activity-window_proc_dispatch_1
    dd       busy_notification-window_proc_dispatch_1
    dd       L_do_show_summary-window_proc_dispatch_1
    dd       L_do_coordinator_schedule_finished-window_proc_dispatch_1
    dd       L_do_discovery_finished-window_proc_dispatch_1
    dd       L_do_pulsarr_key_finished-window_proc_dispatch_1
    dd       L_do_update_check_finished-window_proc_dispatch_1
    dd       L_do_update_download_finished-window_proc_dispatch_1
    dd       L_test_loword_lparam-window_proc_dispatch_1
    dd       L_do_show_window-window_proc_dispatch_1
    dd       L_do_layout_all-window_proc_dispatch_1
window_proc ENDP

; panel_proc(HWND window, UINT message, WPARAM wparam, LPARAM lparam) -> LRESULT CALLBACK
panel_proc PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 96
    .endprolog
    mov      rbx, r9
    mov      rsi, r8
    mov      r14d, edx
    mov      r15, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 88], rax
    mov      edx, -21
    call     qword ptr [__imp_GetWindowLongPtrW]
    imul     rcx, rax, 10272
    lea      rdx, [win_instance]
    lea      rdi, [rcx + rdx]
    add      rdi, 6752
    cmp      r14d, 276
    jg       L_branch
    mov      r12d, 1
    cmp      r14d, 42
    jg       L_branch_2
    cmp      r14d, 5
    je       L_do_layout_panel
    cmp      r14d, 15
    je       L_do_paint_panel
    cmp      r14d, 20
    jne      L_return_defwindowprocw_window_message_wparam_l
    jmp      L_branch_5
L_branch:
    cmp      r14d, 311
    jg       L_branch_3
    lea      eax, [r14 - 307]
    cmp      eax, 3
    jb       L_return_ui_on_ctlcolor_message_hdc_wparam_hwnd
    cmp      r14d, 277
    jne      L_return_defwindowprocw_window_message_wparam_l
    movups   xmm0, xmmword ptr [k_panel_proc_info+12]
    lea      rbx, [rsp + 32]
    movups   xmmword ptr [rbx + 12], xmm0
    movups   xmm0, xmmword ptr [k_panel_proc_info]
    movaps   xmmword ptr [rbx], xmm0
    lea      rdx, [rsp + 72]
    mov      rcx, r15
    call     qword ptr [__imp_GetClientRect]
    mov      rcx, r15
    mov      edx, 1
    mov      r8, rbx
    call     qword ptr [__imp_GetScrollInfo]
    cmp      si, 7
    ja       L_next_3
    movzx    eax, si
    lea      rcx, [panel_proc_dispatch]
    movsxd   rax, dword ptr [rcx + 4*rax]
    add      rax, rcx
    jmp      rax
L_case_sb_thumbtrack:
    mov      esi, dword ptr [rsp + 56]
    jmp      L_next_2
L_branch_2:
    cmp      r14d, 43
    je       L_do_ui_on_draw_item
    cmp      r14d, 78
    je       L_do_GetParent
    cmp      r14d, 273
    jne      L_return_defwindowprocw_window_message_wparam_l
L_do_GetParent:
    mov      rcx, r15
    call     qword ptr [__imp_GetParent]
    mov      rcx, qword ptr [rsp + 88]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    mov      rcx, rax
    mov      edx, r14d
    mov      r8, rsi
    mov      r9, rbx
    add      rsp, 96
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r14
    pop      r15
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      qword ptr [__imp_SendMessageW]
L_branch_3:
    cmp      r14d, 312
    je       L_return_ui_on_ctlcolor_message_hdc_wparam_hwnd
    cmp      r14d, 522
    jne      L_return_defwindowprocw_window_message_wparam_l
    lea      rbx, [rsp + 32]
    mov      dword ptr [rbx], 3
    mov      ecx, 104
    xor      edx, edx
    mov      r8, rbx
    xor      r9d, r9d
    call     qword ptr [__imp_SystemParametersInfoW]
    mov      ebx, dword ptr [rbx]
    cmp      ebx, 21
    jb       L_do_ui_px
    mov      dword ptr [rsp + 32], 10
    mov      ebx, 10
L_do_ui_px:
    mov      ebp, dword ptr [rdi + 8]
    mov      ecx, 28
    call     ui_px
    imul     ebx, eax
    sar      esi, 16
    mov      ecx, esi
    mov      edx, ebx
    mov      r8d, 120
    call     qword ptr [__imp_MulDiv]
    sub      ebp, eax
    mov      rcx, rdi
    mov      edx, ebp
    jmp      L_do_scroll_panel
L_return_ui_on_ctlcolor_message_hdc_wparam_hwnd:
    mov      rax, qword ptr [rsp + 88]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      ecx, r14d
    mov      rdx, rsi
    mov      r8, rbx
    add      rsp, 96
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r14
    pop      r15
    jmp      ui_on_ctlcolor
L_do_layout_panel:
    cmp      qword ptr [rdi], 0
    je       L_next_3
    cmp      dword ptr [win_tab], eax
    jne      L_branch_4
    mov      ecx, eax
    call     layout_panel
    jmp      L_next_3
L_do_ui_on_draw_item:
    mov      rcx, rbx
    call     ui_on_draw_item
    test     al, al
    jne      L_branch_5
L_return_defwindowprocw_window_message_wparam_l:
    mov      rax, qword ptr [rsp + 88]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      rcx, r15
    mov      edx, r14d
    mov      r8, rsi
    mov      r9, rbx
    add      rsp, 96
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r14
    pop      r15
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      qword ptr [__imp_DefWindowProcW]
L_do_paint_panel:
    mov      rcx, rdi
    call     paint_panel
    jmp      L_next_3
L_branch_4:
    mov      byte ptr [rdi + 16], 1
    jmp      L_next_3
L_case_sb_pageup:
    mov      esi, dword ptr [rdi + 8]
    sub      esi, dword ptr [rsp + 84]
    jmp      L_next_2
L_case_sb_bottom:
    mov      esi, dword ptr [rdi + 12]
    jmp      L_next_2
L_case_sb_pagedown:
    mov      esi, dword ptr [rsp + 84]
    add      esi, dword ptr [rdi + 8]
    jmp      L_next_2
L_case_sb_lineup:
    mov      esi, dword ptr [rdi + 8]
    mov      ecx, 48
    call     ui_px
    sub      esi, eax
    jmp      L_next_2
L_case_sb_linedown:
    mov      ebx, dword ptr [rdi + 8]
    mov      ecx, 48
    call     ui_px
    mov      esi, eax
    add      esi, ebx
    jmp      L_next_2
L_next:
    xor      esi, esi
L_next_2:
    mov      rcx, rdi
    mov      edx, esi
L_do_scroll_panel:
    call     scroll_panel
L_next_3:
    xor      r12d, r12d
L_branch_5:
    mov      rax, qword ptr [rsp + 88]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      rax, r12
    add      rsp, 96
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 88]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
    align 4
panel_proc_dispatch LABEL DWORD
    dd       L_case_sb_lineup-panel_proc_dispatch
    dd       L_case_sb_linedown-panel_proc_dispatch
    dd       L_case_sb_pageup-panel_proc_dispatch
    dd       L_case_sb_pagedown-panel_proc_dispatch
    dd       L_case_sb_thumbtrack-panel_proc_dispatch
    dd       L_case_sb_thumbtrack-panel_proc_dispatch
    dd       L_next-panel_proc_dispatch
    dd       L_case_sb_bottom-panel_proc_dispatch
panel_proc ENDP

; apply_theme(void)
apply_theme PROC PRIVATE FRAME
    push_nv  rsi
    frame_space 48
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 40], rax
    mov      rsi, qword ptr [win_settings]
    add      rsi, 4
    lea      rdx, [s_light]
    mov      rcx, rsi
    call     wide_compare
    test     eax, eax
    je       L_next
    lea      rdx, [s_system]
    mov      rcx, rsi
    call     wide_compare
    mov      ecx, eax
    mov      al, 1
    test     ecx, ecx
    jne      L_do_ui_set_theme
    call     ui_system_uses_dark
    jmp      L_do_ui_set_theme
L_next:
    xor      eax, eax
L_do_ui_set_theme:
    movzx    ecx, al
    lea      rsi, [rsp + 36]
    mov      dword ptr [rsi], ecx
    call     ui_set_theme
    mov      rcx, qword ptr [win_window]
    mov      edx, 20
    mov      r8, rsi
    mov      r9d, 4
    call     qword ptr [__imp_DwmSetWindowAttribute]
    mov      rcx, qword ptr [win_panels]
    call     ui_theme_scrollbars
    mov      rcx, qword ptr [win_panels+10272]
    call     ui_theme_scrollbars
    mov      rcx, qword ptr [win_window]
    call     ui_refresh_controls
    mov      rax, qword ptr [rsp + 40]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 48
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 40]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
apply_theme ENDP

; create_updates_tab(HWND parent)
create_updates_tab PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 376
    .endprolog
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 368], rax
    lea      rcx, [win_summary]
    lea      r8, [s_ready_when_you_are]
    lea      r9, [s_check_now_or_enable_a_schedule_in_settings_sche]
    mov      rdx, rsi
    call     create_info
    xor      edi, edi
    mov      dword ptr [rsp + 32], edi
    lea      rdx, [s_your_applications]
    mov      rcx, rsi
    mov      r8d, 5
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [win_apps_title], rax
    mov      dword ptr [rsp + 32], edi
    lea      rdx, [s_empty]
    mov      r12d, 1
    mov      rcx, rsi
    xor      r8d, r8d
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_monitored_text], rax
    lea      r13, [win_instance]
    mov      r14, qword ptr [__imp_SendMessageW]
    xor      ebx, ebx
L_do_settings_program:
    mov      rcx, qword ptr [win_settings]
    mov      edx, edi
    call     settings_program
    lea      rcx, [rbx + r13]
    add      rcx, 27384
    mov      qword ptr [rsp + 40], rcx
    mov      qword ptr [rcx - 16], rax
    mov      byte ptr [rcx - 8], 1
    mov      dword ptr [rcx - 4], 0
    mov      edx, 96
    lea      r15, [s_not_checked]
    mov      r8, r15
    call     str_copy
    lea      rcx, [rbx + r13]
    add      rcx, 27576
    mov      edx, 96
    mov      r8, r15
    call     str_copy
    lea      r15, [rbx + r13]
    add      r15, 27768
    mov      edx, 1024
    mov      rcx, r15
    lea      r8, [s_ready_to_check_for_updates]
    call     str_copy
    mov      ecx, edi
    call     app_name
    mov      dword ptr [rsp + 32], r12d
    mov      rcx, rsi
    mov      rdx, rax
    mov      r8d, 4
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [r15 + 2048], rax
    mov      ecx, edi
    call     app_description
    mov      dword ptr [rsp + 32], r12d
    mov      rcx, rsi
    mov      rdx, rax
    mov      r8d, 2
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [r15 + 2056], rax
    mov      dword ptr [rsp + 32], r12d
    mov      rcx, rsi
    lea      rbp, [s_empty]
    mov      rdx, rbp
    mov      r8d, 1
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [r15 + 2064], rax
    mov      dword ptr [rsp + 32], r12d
    mov      rcx, rsi
    mov      rdx, rbp
    mov      r8d, 2
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [r15 + 2072], rax
    mov      dword ptr [rsp + 32], r12d
    mov      rcx, rsi
    mov      rdx, rbp
    mov      r8d, 2
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [r15 + 2080], rax
    mov      dword ptr [rsp + 32], r12d
    mov      rcx, rsi
    lea      rdx, [s_monitor]
    xor      r8d, r8d
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [r15 + 2088], rax
    mov      ecx, edi
    call     app_name
    mov      edx, 160
    lea      rbp, [rsp + 48]
    mov      rcx, rbp
    lea      r8, [s_monitor_s]
    mov      r9, rax
    call     str_fmt
    mov      edx, edi
    or       edx, 200
    mov      dword ptr [rsp + 32], r12d
    mov      rcx, rsi
    mov      r8, rbp
    mov      r9d, 2
    call     ui_button
    mov      qword ptr [r15 + 2096], rax
    mov      dword ptr [rsp + 32], r12d
    mov      rcx, rsi
    lea      rdx, [s_automatic_install]
    xor      r8d, r8d
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [r15 + 2104], rax
    mov      ecx, edi
    call     app_name
    mov      edx, 160
    mov      rcx, rbp
    lea      r8, [s_automatically_install_updates_for_s]
    mov      r9, rax
    call     str_fmt
    lea      edx, [rdi + 210]
    mov      dword ptr [rsp + 32], r12d
    mov      rcx, rsi
    mov      r8, rbp
    mov      r9d, 2
    call     ui_button
    mov      qword ptr [r15 + 2112], rax
    mov      rax, qword ptr [rsp + 40]
    mov      rax, qword ptr [rax - 16]
    movzx    r8d, byte ptr [rax + 4]
    mov      rcx, qword ptr [r15 + 2096]
    mov      edx, 241
    xor      r9d, r9d
    call     r14
    call     app_is_development
    mov      r8d, 0
    test     al, al
    jne      L_branch
    mov      rax, qword ptr [rbx + r13 + 27368]
    movzx    r8d, byte ptr [rax + 5]
L_branch:
    mov      rcx, qword ptr [rbx + r13 + 29880]
    mov      edx, 241
    xor      r9d, r9d
    call     r14
    inc      edi
    add      rbx, 2536
    cmp      rbx, 12680
    jne      L_do_settings_program
    xor      edi, edi
    mov      dword ptr [rsp + 32], edi
    lea      rdx, [s_recent_activity]
    mov      rcx, rsi
    mov      r8d, 5
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [win_activity_title], rax
    mov      dword ptr [rsp + 32], edi
    lea      r8, [s_open_log_folder]
    mov      rcx, rsi
    mov      edx, ID_OPEN_LOGS
    xor      r9d, r9d
    call     ui_button
    mov      qword ptr [win_open_logs], rax
    mov      dword ptr [rsp + 32], 1
    lea      rdx, [s_your_checks_and_update_results_will_appear_here]
    mov      rcx, rsi
    xor      r8d, r8d
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_empty_activity], rax
    mov      rax, qword ptr [rsp + 368]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 376
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 368]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
create_updates_tab ENDP

; create_settings_tab(HWND parent)
create_settings_tab PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 56
    .endprolog
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 48], rax
    lea      rbx, [rsp + 44]
    mov      dword ptr [rbx], 6
    xor      edi, edi
    xor      ecx, ecx
    mov      edx, 536875020
    mov      r8, rbx
    mov      r9d, 2
    call     qword ptr [__imp_GetLocaleInfoEx]
    mov      ecx, dword ptr [rbx]
    lea      eax, [rcx + 1]
    mov      rdx, 24924924A0000000h
    mul      rdx
    lea      eax, [8*rdx]
    sub      edx, eax
    lea      eax, [rcx + rdx]
    inc      eax
    mov      dword ptr [win_first_day], eax
    mov      dword ptr [rsp + 32], edi
    lea      rdx, [s_make_it_run_your_way]
    mov      rcx, rsi
    mov      r8d, 5
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [win_settings_title], rax
    mov      dword ptr [rsp + 32], edi
    lea      rdx, [s_preferences_and_automatically_found_keys_save_t]
    mov      ebp, 1
    mov      rcx, rsi
    xor      r8d, r8d
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_settings_intro], rax
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_scheduled_updates]
    mov      rcx, rsi
    mov      r8d, 4
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [win_schedule_title], rax
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_check_monitored_apps_and_apply_their_automatic]
    mov      rcx, rsi
    xor      r8d, r8d
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_schedule_description], rax
    mov      dword ptr [rsp + 32], ebp
    lea      r8, [s_enable_scheduled_updates]
    mov      rcx, rsi
    mov      edx, ID_SCHEDULE_TOGGLE
    mov      r9d, 2
    call     ui_button
    mov      qword ptr [win_schedule_toggle], rax
    mov      r8, qword ptr [win_settings]
    add      r8, 40
    lea      rcx, [win_schedule_timing]
    mov      rdx, rsi
    mov      r9d, 240
    call     create_timing
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_empty]
    mov      rcx, rsi
    xor      r8d, r8d
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_schedule_detail], rax
    mov      dword ptr [rsp + 32], ebp
    lea      r8, [s_check_now]
    mov      rcx, rsi
    mov      edx, ID_SCHEDULE_CHECK_NOW
    xor      r9d, r9d
    call     ui_button
    mov      qword ptr [win_schedule_check_now], rax
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_the_app_must_be_running_for_scheduled_checks_mi]
    mov      rcx, rsi
    mov      r8d, 2
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_schedule_note], rax
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_wait_while_apps_are_in_use]
    mov      rcx, rsi
    mov      r8d, 4
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [win_usage_title], rax
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_automatic_installs_skip_a_checked_app_while_it]
    mov      rcx, rsi
    xor      r8d, r8d
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_usage_description], rax
    lea      r14, [win_rows+2528]
    mov      rbx, qword ptr [__imp_SendMessageW]
L_do_app_name:
    mov      ecx, edi
    call     app_name
    lea      edx, [rdi + 220]
    mov      dword ptr [rsp + 32], ebp
    mov      rcx, rsi
    mov      r8, rax
    mov      r9d, 3
    call     ui_button
    mov      qword ptr [r14 - 8], rax
    mov      ecx, edi
    call     app_usage_description
    mov      dword ptr [rsp + 32], ebp
    mov      rcx, rsi
    mov      rdx, rax
    mov      r8d, 2
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [r14], rax
    mov      rax, qword ptr [r14 - 2528]
    movzx    r8d, byte ptr [rax + PROGRAM_WAIT]
    mov      rcx, qword ptr [r14 - 8]
    mov      edx, 241
    xor      r9d, r9d
    call     rbx
    inc      rdi
    add      r14, 2536
    cmp      rdi, 5
    jne      L_do_app_name
    mov      edi, 1
    mov      dword ptr [rsp + 32], edi
    lea      rdx, [s_pulsarr_api_key]
    xor      r14d, r14d
    mov      rcx, rsi
    mov      r8d, 1
    xor      r9d, r9d
    call     ui_label
    ; Shown only when Pulsarr requires sign-in, so its busy check needs a key.
    mov      qword ptr [win_pulsarr_key_title], rax
    mov      dword ptr [rsp + 32], edi
    lea      rdx, [s_pulsarr_requires_sign_in_so_the_updater_needs_a]
    mov      rcx, rsi
    mov      r8d, 2
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_pulsarr_key_description], rax
    mov      rcx, rsi
    mov      edx, ID_PULSARR_KEY
    mov      r8b, 1
    xor      r9d, r9d
    call     ui_edit
    mov      qword ptr [win_pulsarr_key], rax
    mov      dword ptr [rsp + 32], edi
    lea      r8, [s_show]
    mov      rcx, rsi
    mov      edx, ID_PULSARR_KEY_SHOW
    xor      r9d, r9d
    call     ui_button
    mov      qword ptr [win_pulsarr_key_show], rax
    mov      dword ptr [rsp + 32], edi
    lea      r8, [s_find_key]
    mov      rcx, rsi
    mov      edx, ID_FIND_PULSARR_KEY
    xor      r9d, r9d
    call     ui_button
    mov      qword ptr [win_find_pulsarr_key], rax
    mov      dword ptr [rsp + 32], edi
    lea      rdx, [s_empty]
    mov      rcx, rsi
    mov      r8d, 2
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_pulsarr_key_status], rax
    mov      dword ptr [rsp + 32], edi
    lea      rdx, [s_appearance_background_behavior]
    mov      rcx, rsi
    mov      r8d, 4
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [win_appearance_title], rax
    mov      dword ptr [rsp + 32], edi
    lea      rdx, [s_color_mode]
    mov      rcx, rsi
    xor      r8d, r8d
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [win_theme_label], rax
    mov      rcx, rsi
    mov      edx, ID_THEME
    call     ui_combo
    mov      rdi, rax
    mov      qword ptr [win_theme], rax
    lea      r15, [create_settings_tab_themes]
L_loop_int_i_0_i_count_i:
    mov      r9, qword ptr [r14 + r15]
    mov      rcx, rdi
    mov      edx, 323
    xor      r8d, r8d
    call     rbx
    add      r14, 8
    cmp      r14, 24
    jne      L_loop_int_i_0_i_count_i
    mov      ebp, 1
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_keep_running_in_the_notification_area]
    xor      r14d, r14d
    mov      rcx, rsi
    xor      r8d, r8d
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [win_tray_label], rax
    mov      dword ptr [rsp + 32], ebp
    lea      r8, [s_minimize_and_close_to_tray]
    mov      rcx, rsi
    mov      edx, ID_TRAY
    mov      r9d, 2
    call     ui_button
    mov      qword ptr [win_tray_toggle], rax
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_minimize_or_close_the_window_to_hide_it_right_c]
    mov      rcx, rsi
    mov      r8d, 2
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_tray_note], rax
    mov      dword ptr [rsp + 32], ebp
    lea      r8, [s_start_in_the_notification_area]
    mov      rcx, rsi
    mov      edx, ID_START_MINIMIZED
    mov      r9d, 3
    call     ui_button
    mov      qword ptr [win_start_minimized], rax
    mov      dword ptr [rsp + 32], ebp
    lea      r8, [s_start_with_windows_when_i_sign_in]
    mov      rcx, rsi
    mov      edx, ID_STARTUP
    mov      r9d, 3
    call     ui_button
    mov      qword ptr [win_startup], rax
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_auto_update]
    mov      rcx, rsi
    mov      r8d, 4
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [win_app_update_title], rax
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_keep_media_center_updater_itself_up_to_date_wit]
    mov      rcx, rsi
    xor      r8d, r8d
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_app_update_description], rax
    lea      rcx, [win_app_update_unavailable]
    lea      r8, [s_only_for_installed_copies]
    lea      r9, [s_auto_update_works_when_media_center_updater_was]
    mov      rdx, rsi
    call     create_info
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_check_for_new_versions]
    mov      rcx, rsi
    xor      r8d, r8d
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [win_app_update_check_label], rax
    mov      dword ptr [rsp + 32], ebp
    lea      r8, [s_check_for_new_versions_of_media_center_updater]
    mov      rcx, rsi
    mov      edx, ID_APP_UPDATE_CHECK_TOGGLE
    mov      r9d, 2
    call     ui_button
    mov      qword ptr [win_app_update_check_toggle], rax
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_checks_when_the_app_starts_and_at_the_times_cho]
    mov      rcx, rsi
    mov      r8d, 2
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_app_update_check_note], rax
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_install_new_versions_automatically]
    mov      rcx, rsi
    xor      r8d, r8d
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [win_app_update_install_label], rax
    mov      dword ptr [rsp + 32], ebp
    lea      r8, [s_install_new_versions_of_media_center_updater_au]
    mov      rcx, rsi
    mov      edx, ID_APP_UPDATE_INSTALL_TOGGLE
    mov      r9d, 2
    call     ui_button
    mov      qword ptr [win_app_update_install_toggle], rax
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_waits_until_no_app_updates_are_running_then_ins]
    mov      rcx, rsi
    mov      r8d, 2
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_app_update_install_note], rax
    mov      r8, qword ptr [win_settings]
    add      r8, 116
    lea      rcx, [win_app_update_timing]
    mov      rdx, rsi
    mov      r9d, 270
    call     create_timing
    mov      dword ptr [rsp + 32], ebp
    lea      rdi, [s_empty]
    mov      rcx, rsi
    mov      rdx, rdi
    mov      r8d, 2
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_app_update_next], rax
    mov      dword ptr [rsp + 32], ebp
    lea      r8, [s_check_now]
    mov      rcx, rsi
    mov      edx, ID_APP_UPDATE_CHECK
    xor      r9d, r9d
    call     ui_button
    mov      qword ptr [win_app_update_check], rax
    mov      dword ptr [rsp + 32], ebp
    lea      r8, [s_install_update]
    mov      rcx, rsi
    mov      edx, ID_APP_UPDATE_INSTALL
    mov      r9d, 1
    call     ui_button
    mov      qword ptr [win_app_update_install], rax
    mov      rcx, rsi
    mov      edx, 1
    call     ui_spinner
    mov      qword ptr [win_app_update_ring], rax
    mov      dword ptr [rsp + 32], ebp
    mov      rcx, rsi
    mov      rdx, rdi
    xor      r8d, r8d
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_app_update_status], rax
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_radarr_sonarr_connections]
    mov      rcx, rsi
    mov      r8d, 4
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [win_connections_title], rax
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_an_api_key_is_like_a_password_that_lets_this_up]
    mov      rcx, rsi
    xor      r8d, r8d
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_connections_intro], rax
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_if_a_key_is_missing_or_has_changed_choose_find]
    mov      rcx, rsi
    xor      r8d, r8d
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_connections_help], rax
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_radarr_url]
    mov      rcx, rsi
    xor      r8d, r8d
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [win_radarr_url_label], rax
    lea      r9, [s_http_localhost_7878]
    mov      rcx, rsi
    mov      edx, ID_RADARR_URL
    xor      r8d, r8d
    call     ui_edit
    mov      qword ptr [win_radarr_url], rax
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_radarr_api_key]
    mov      rcx, rsi
    xor      r8d, r8d
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [win_radarr_key_label], rax
    mov      rcx, rsi
    mov      edx, ID_RADARR_KEY
    mov      r8b, 1
    xor      r9d, r9d
    call     ui_edit
    mov      qword ptr [win_radarr_key], rax
    mov      dword ptr [rsp + 32], ebp
    lea      rbx, [s_show]
    mov      rcx, rsi
    mov      edx, ID_RADARR_KEY_SHOW
    mov      r8, rbx
    xor      r9d, r9d
    call     ui_button
    mov      qword ptr [win_radarr_key_show], rax
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_looking_for_radarr_s_key]
    mov      rcx, rsi
    xor      r8d, r8d
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_radarr_key_status], rax
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_sonarr_url]
    mov      rcx, rsi
    xor      r8d, r8d
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [win_sonarr_url_label], rax
    lea      r9, [s_http_localhost_8989]
    mov      rcx, rsi
    mov      edx, ID_SONARR_URL
    xor      r8d, r8d
    call     ui_edit
    mov      qword ptr [win_sonarr_url], rax
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_sonarr_api_key]
    mov      rcx, rsi
    xor      r8d, r8d
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [win_sonarr_key_label], rax
    mov      rcx, rsi
    mov      edx, ID_SONARR_KEY
    mov      r8b, 1
    xor      r9d, r9d
    call     ui_edit
    mov      qword ptr [win_sonarr_key], rax
    mov      dword ptr [rsp + 32], ebp
    mov      rcx, rsi
    mov      edx, ID_SONARR_KEY_SHOW
    mov      r8, rbx
    xor      r9d, r9d
    call     ui_button
    mov      qword ptr [win_sonarr_key_show], rax
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_looking_for_sonarr_s_key]
    mov      rcx, rsi
    xor      r8d, r8d
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_sonarr_key_status], rax
    mov      dword ptr [rsp + 32], ebp
    lea      r8, [s_find_api_keys_again]
    mov      rcx, rsi
    mov      edx, ID_FIND_KEYS
    xor      r9d, r9d
    call     ui_button
    mov      qword ptr [win_find_keys], rax
    mov      dword ptr [rsp + 32], ebp
    lea      r8, [s_save_connections]
    mov      rcx, rsi
    mov      edx, ID_SAVE_CONNECTIONS
    xor      r9d, r9d
    call     ui_button
    mov      qword ptr [win_save_connections], rax
    mov      rcx, rsi
    mov      edx, 1
    call     ui_spinner
    mov      qword ptr [win_key_search_ring], rax
    mov      dword ptr [rsp + 32], ebp
    mov      rcx, rsi
    mov      rdx, rdi
    xor      r8d, r8d
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_key_search_status], rax
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_pulsarr_installation]
    mov      rcx, rsi
    mov      r8d, 4
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [win_pulsarr_title], rax
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_for_automatic_updates_pulsarr_needs_its_windows]
    mov      rcx, rsi
    xor      r8d, r8d
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_pulsarr_description], rax
    lea      rcx, [win_pulsarr_setup]
    lea      r8, [s_checking_pulsarr_s_installation]
    lea      r9, [s_checking_whether_this_pc_already_has_the_suppor]
    mov      rdx, rsi
    call     create_info
    lea      rcx, [win_administrator]
    lea      r8, [s_administrator_access]
    lea      r9, [s_installing_windows_apps_and_enabling_sign_in_st]
    mov      rdx, rsi
    call     create_info
    mov      dword ptr [rsp + 32], 2
    lea      r8, [s_restart_as_administrator]
    mov      rcx, rsi
    mov      edx, ID_ELEVATE
    xor      r9d, r9d
    call     ui_button
    mov      qword ptr [win_administrator+16], rax
    mov      qword ptr [win_elevate], rax
    mov      dword ptr [rsp + 32], r14d
    mov      rcx, rsi
    mov      rdx, rdi
    xor      r8d, r8d
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_settings_status], rax
    mov      dword ptr [rsp + 32], r14d
    lea      r8, [s_exit_media_center_updater]
    mov      rcx, rsi
    mov      edx, ID_EXIT
    xor      r9d, r9d
    call     ui_button
    mov      qword ptr [win_exit_button], rax
    mov      dword ptr [rsp + 32], r14d
    lea      rdx, [s_version_app_version]
    mov      rcx, rsi
    mov      r8d, 2
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [win_version_text], rax
    mov      rcx, qword ptr [win_schedule_check_now]
    lea      rdx, [s_run_a_scheduled_check_now_check_monitored_apps]
    call     ui_add_tooltip
    mov      rcx, qword ptr [win_find_pulsarr_key]
    lea      rdx, [s_read_an_api_key_from_pulsarr_s_database_on_this]
    call     ui_add_tooltip
    mov      rcx, qword ptr [win_find_keys]
    lea      rdx, [s_read_radarr_sonarr_and_pulsarr_s_settings_on_th]
    call     ui_add_tooltip
    mov      rax, qword ptr [rsp + 48]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 56
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 48]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
create_settings_tab ENDP

; load_controls(void)
load_controls PROC PRIVATE FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 616
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 608], rax
    mov      rdi, qword ptr [win_settings]
    lea      rsi, [rdi + 4]
    lea      rdx, [s_light]
    mov      rcx, rsi
    call     wide_compare
    test     eax, eax
    je       L_next
    lea      rdx, [s_system]
    mov      rcx, rsi
    call     wide_compare
    xor      r8d, r8d
    test     eax, eax
    sete     r8b
    add      r8d, r8d
    jmp      L_next_2
L_next:
    mov      r8d, 1
L_next_2:
    mov      rcx, qword ptr [win_theme]
    mov      rsi, qword ptr [__imp_SendMessageW]
    mov      edx, 334
    xor      r9d, r9d
    call     rsi
    movzx    r8d, byte ptr [rdi + 38]
    mov      rcx, qword ptr [win_schedule_toggle]
    mov      edx, 241
    xor      r9d, r9d
    call     rsi
    lea      rcx, [win_schedule_timing]
    call     load_timing
    lea      rcx, [win_app_update_timing]
    call     load_timing
    movzx    r8d, byte ptr [rdi + 36]
    mov      rcx, qword ptr [win_tray_toggle]
    mov      edx, 241
    xor      r9d, r9d
    call     rsi
    movzx    r8d, byte ptr [rdi + 37]
    mov      rcx, qword ptr [win_start_minimized]
    mov      edx, 241
    xor      r9d, r9d
    call     rsi
    movzx    r8d, byte ptr [rdi + 112]
    mov      rcx, qword ptr [win_app_update_check_toggle]
    mov      edx, 241
    xor      r9d, r9d
    call     rsi
    movzx    r8d, byte ptr [rdi + 113]
    mov      rcx, qword ptr [win_app_update_install_toggle]
    mov      edx, 241
    xor      r9d, r9d
    call     rsi
    call     self_update_is_installed_copy
    xor      al, 1
    lea      rcx, [win_app_update_unavailable]
    mov      edx, eax
    call     info_open
    lea      r8, [s_you_have_version_app_version]
    lea      rcx, [rsp + 208]
    mov      edx, 200
    call     str_copy
    cmp      byte ptr [rdi + 144], 1
    jne      L_do_ui_set_text
    mov      rcx, qword ptr [rdi + 152]
    lea      rsi, [rsp + 48]
    mov      qword ptr [rsp + 32], rsi
    mov      qword ptr [rsp + 40], 80
    lea      rdx, [s_mmm_d]
    lea      r8, [s_at]
    lea      r9, [s_h_mm_tt]
    call     time_format_local
    lea      r8, [s_last_checked]
    lea      rdi, [rsp + 208]
    mov      edx, 200
    mov      rcx, rdi
    call     str_cat
    mov      edx, 200
    mov      rcx, rdi
    mov      r8, rsi
    call     str_cat
    lea      r8, [s_dot]
    mov      edx, 200
    mov      rcx, rdi
    call     str_cat
L_do_ui_set_text:
    mov      rcx, qword ptr [win_app_update_status]
    lea      rdx, [rsp + 208]
    call     ui_set_text
    mov      rcx, qword ptr [win_settings]
    mov      edx, 2
    call     settings_program
    lea      rdx, [rax + 6]
    mov      rcx, qword ptr [win_radarr_url]
    mov      rdi, qword ptr [__imp_SetWindowTextW]
    call     rdi
    mov      rcx, qword ptr [win_settings]
    mov      edx, 2
    call     settings_program
    mov      esi, PROGRAM_KEY
    lea      rdx, [rax + rsi]
    mov      rcx, qword ptr [win_radarr_key]
    call     rdi
    mov      rcx, qword ptr [win_settings]
    mov      edx, 3
    call     settings_program
    lea      rdx, [rax + 6]
    mov      rcx, qword ptr [win_sonarr_url]
    call     rdi
    mov      rcx, qword ptr [win_settings]
    mov      edx, 3
    call     settings_program
    lea      rdx, [rax + rsi]
    mov      rcx, qword ptr [win_sonarr_key]
    call     rdi
    mov      rcx, qword ptr [win_settings]
    mov      edx, 4
    call     settings_program
    add      rsi, rax
    mov      rcx, qword ptr [win_pulsarr_key]
    mov      rdx, rsi
    call     rdi
    call     app_is_development
    test     al, al
    je       L_do_is_administrator
    lea      rcx, [win_administrator]
    xor      edx, edx
    call     info_open
    mov      rcx, qword ptr [win_settings_status]
    lea      rdx, [s_development_copy_checks_only_including_schedule]
    call     set_text
    jmp      L_do_xmalloc
L_do_is_administrator:
    call     is_administrator
    xor      al, 1
    lea      rcx, [win_administrator]
    mov      edx, eax
    call     info_open
L_do_xmalloc:
    mov      ecx, 66240
    call     xmalloc
    mov      rsi, rax
    mov      rcx, qword ptr [win_store]
    mov      rdx, rax
    mov      r8d, 30
    call     store_read_recent_activity
    mov      dword ptr [win_activity_count], eax
    test     eax, eax
    jle      L_do_xfree
    lea      rdi, [win_activity_rows]
    xor      r14d, r14d
    mov      rbx, rsi
L_do_bind_activity:
    mov      rcx, rdi
    mov      rdx, rbx
    call     bind_activity
    inc      r14
    movsxd   rax, dword ptr [win_activity_count]
    add      rdi, 24
    add      rbx, ACTIVITY_BYTES
    cmp      r14, rax
    jl       L_do_bind_activity
L_do_xfree:
    mov      rcx, rsi
    call     xfree
    cmp      dword ptr [win_activity_count], 0
    sete     dl
    mov      rcx, qword ptr [win_empty_activity]
    call     show_control
    mov      rax, qword ptr [rsp + 608]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 616
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 608]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
load_controls ENDP

; on_result(void *context, const UpdateResult *result)
on_result PROC PRIVATE
    mov      r8, rdx
    mov      r9d, RESULT_BYTES
    mov      ecx, WM_APP_RESULT
    xor      edx, edx
    jmp      post_copy
on_result ENDP

; on_activity(void *context, const ActivityEntry *entry)
on_activity PROC PRIVATE
    mov      r8, rdx
    mov      r9d, ACTIVITY_BYTES
    mov      ecx, WM_APP_ACTIVITY
    xor      edx, edx
    jmp      post_copy
on_activity ENDP

; on_busy(void *context, bool is_busy)
on_busy PROC PRIVATE
    ; start_run applies the busy state synchronously before returning to Windows.
    test     dl, dl
    jne      already_handled
    xor      r8d, r8d
    mov      rcx, qword ptr [win_window]
    mov      edx, WM_APP_BUSY
    xor      r9d, r9d
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      qword ptr [__imp_PostMessageW]
already_handled:
    ret
on_busy ENDP

; on_summary(void *context, const wchar_t *summary, bool finished)
on_summary PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      ebx, r8d
    mov      rsi, rdx
    mov      rcx, rdx
    call     wide_length
    lea      r9, [2*rax + 2]
    movzx    edx, bl
    mov      ecx, WM_APP_SUMMARY
    mov      r8, rsi
    add      rsp, 40
    pop      rbx
    pop      rsi
    jmp      post_copy
on_summary ENDP

; refresh_preferences(void)
refresh_preferences PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 208
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 200], rax
    mov      rcx, qword ptr [win_schedule_toggle]
    xor      esi, esi
    mov      edx, 240
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    mov      edx, 0
    cmp      rax, 1
    jne      L_do_enable_timing
    mov      rcx, qword ptr [win_coordinator]
    call     coordinator_is_busy
    mov      edx, eax
    xor      dl, 1
L_do_enable_timing:
    lea      rdi, [win_schedule_timing]
    mov      rcx, rdi
    call     enable_timing
    mov      rcx, rdi
    call     show_timing_mode
    lea      rcx, [win_app_update_timing]
    call     show_timing_mode
    mov      rcx, qword ptr [win_tray_toggle]
    mov      rdi, qword ptr [__imp_SendMessageW]
    mov      edx, 240
    xor      r8d, r8d
    xor      r9d, r9d
    call     rdi
    cmp      rax, 1
    sete     dl
    mov      rcx, qword ptr [win_start_minimized]
    call     enable_control
    mov      rcx, qword ptr [win_tray_toggle]
    mov      edx, 240
    xor      r8d, r8d
    xor      r9d, r9d
    call     rdi
    cmp      rax, 1
    lea      rax, [s_close_to_tray_is_on]
    lea      rdx, [s_closing_the_window_exits_the_app]
    cmove    rdx, rax
    mov      rcx, qword ptr [win_background_text]
    call     set_text
    lea      rdi, [win_instance]
    xor      ebx, ebx
L_do_refresh_row:
    lea      rcx, [rbx + rdi]
    add      rcx, 27368
    mov      rax, qword ptr [rcx]
    movzx    eax, byte ptr [rax + 4]
    add      esi, eax
    call     refresh_row
    add      rbx, 2536
    cmp      rbx, 12680
    jne      L_do_refresh_row
    mov      dword ptr [rsp + 32], 5
    lea      r8, [s_d_of_d_monitored]
    lea      rdi, [rsp + 40]
    mov      edx, 80
    mov      rcx, rdi
    mov      r9d, esi
    call     str_fmt
    mov      rcx, qword ptr [win_monitored_text]
    mov      rdx, rdi
    call     set_text
    call     refresh_pulsarr_key_panel
    call     refresh_schedule_text
    call     refresh_app_update_controls
    mov      rcx, qword ptr [win_panels+10272]
    xor      edx, edx
    xor      r8d, r8d
    call     qword ptr [__imp_InvalidateRect]
    mov      rax, qword ptr [rsp + 200]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 208
    pop      rbx
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 200]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
refresh_preferences ENDP

; set_busy(bool is_busy)
set_busy PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      ebx, ecx
    mov      sil, byte ptr [win_retrieving_keys]
    or       sil, cl
    mov      ebp, esi
    xor      bpl, 1
    test     cl, cl
    je       L_next
    xor      edi, edi
    jmp      L_do_enable_control
L_next:
    mov      rax, qword ptr [win_settings]
    mov      dil, byte ptr [rax + 38]
L_do_enable_control:
    mov      rcx, qword ptr [win_check]
    and      bpl, 1
    mov      edx, ebp
    call     enable_control
    call     app_is_development
    or       al, sil
    not      al
    mov      rcx, qword ptr [win_install]
    and      al, 1
    mov      edx, eax
    call     enable_control
    mov      rcx, qword ptr [win_schedule_check_now]
    mov      edx, ebp
    call     enable_control
    mov      rcx, qword ptr [win_busy_ring]
    mov      edx, ebx
    call     ui_spinner_set
    mov      rcx, qword ptr [win_save_connections]
    mov      edx, ebp
    call     enable_control
    mov      rcx, qword ptr [win_find_keys]
    mov      edx, ebp
    call     enable_control
    mov      rcx, qword ptr [win_radarr_url]
    mov      edx, ebp
    call     enable_control
    mov      rcx, qword ptr [win_radarr_key]
    mov      edx, ebp
    call     enable_control
    mov      rcx, qword ptr [win_sonarr_url]
    mov      edx, ebp
    call     enable_control
    mov      rcx, qword ptr [win_sonarr_key]
    mov      edx, ebp
    call     enable_control
    mov      rcx, qword ptr [win_pulsarr_key]
    mov      edx, ebp
    call     enable_control
    mov      rcx, qword ptr [win_find_pulsarr_key]
    mov      edx, ebp
    call     enable_control
    test     bl, bl
    je       L_next_2
    xor      edx, edx
    jmp      L_do_enable_control_2
L_next_2:
    mov      rax, qword ptr [win_store]
    cmp      word ptr [rax + 2048], 0
    sete     dl
L_do_enable_control_2:
    mov      rcx, qword ptr [win_schedule_toggle]
    call     enable_control
    lea      rcx, [win_schedule_timing]
    mov      edx, edi
    call     enable_timing
    call     app_is_development
    or       al, sil
    not      al
    mov      rcx, qword ptr [win_elevate]
    and      al, 1
    mov      edx, eax
    call     enable_control
    call     app_is_development
    or       sil, al
    not      sil
    mov      rcx, qword ptr [win_startup]
    and      sil, 1
    mov      edx, esi
    call     enable_control
    xor      bl, 1
    lea      rsi, [win_rows]
    mov      edi, APP_COUNT
next_enabled_row:
    mov      byte ptr [rsi + 8], bl
    mov      rcx, rsi
    call     enable_row
    add      rsi, 2536
    dec      rdi
    jne      next_enabled_row
    call     refresh_schedule_text
    call     refresh_app_update_controls
    mov      rcx, qword ptr [win_panels+10272]
    xor      edx, edx
    xor      r8d, r8d
    add      rsp, 40
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      qword ptr [__imp_InvalidateRect]
set_busy ENDP

; show_summary(const wchar_t *title, const wchar_t *message, Severity severity)
show_summary PROC PRIVATE
    mov      r9d, r8d
    mov      r8, rdx
    mov      rdx, rcx
    lea      rcx, [win_summary]
    jmp      info_set
show_summary ENDP

; layout_all(void)
layout_all PROC PRIVATE FRAME
    frame_space 40
    .endprolog
    mov      byte ptr [win_layout_pending], 0
    call     layout_window
    mov      al, 1
    mov      byte ptr [win_panels+10288], al
    mov      byte ptr [win_panels+16], al
    mov      ecx, dword ptr [win_tab]
    add      rsp, 40
    jmp      layout_panel
layout_all ENDP

; refresh_schedule_text(void)
refresh_schedule_text PROC PRIVATE FRAME
    push_nv  rsi
    frame_space 704
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 696], rax
    mov      rax, qword ptr [win_settings]
    cmp      byte ptr [rax + 38], 0
    je       L_test_w_settings_schedule_enab
    cmp      byte ptr [rax + 88], 1
    jne      L_next
    mov      rcx, qword ptr [rax + 96]
    lea      rsi, [rsp + 56]
    mov      qword ptr [rsp + 32], rsi
    mov      qword ptr [rsp + 40], 120
    lea      rdx, [s_ddd_mmm_d]
    lea      r8, [s_at]
    lea      r9, [s_h_mm_tt]
    call     time_format_local
    lea      r8, [s_next_scheduled_check_s]
    lea      rcx, [rsp + 296]
    mov      edx, 200
    mov      r9, rsi
    call     str_fmt
    jmp      L_do_set_text
L_test_w_settings_schedule_enab:
    lea      r8, [s_schedule_is_off_you_can_check_for_updates_at_an]
    jmp      L_do_str_copy
L_next:
    lea      r8, [s_scheduled_checks_are_enabled]
L_do_str_copy:
    lea      rcx, [rsp + 296]
    mov      edx, 200
    call     str_copy
L_do_set_text:
    mov      rcx, qword ptr [win_schedule_detail]
    lea      rsi, [rsp + 296]
    mov      rdx, rsi
    call     set_text
    mov      rcx, qword ptr [win_coordinator]
    call     coordinator_is_busy
    lea      rdx, [s_update_check_in_progress]
    test     al, al
    cmove    rdx, rsi
    mov      rcx, qword ptr [win_next_run_text]
    call     set_text
    mov      rax, qword ptr [rsp + 696]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 704
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 696]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
refresh_schedule_text ENDP

; refresh_detected_setup(bool replace_existing_keys)
refresh_detected_setup PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rbx
    frame_space 440
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 432], rax
    cmp      byte ptr [win_retrieving_keys], 0
    je       L_do_coordinator_is_busy
L_branch:
    mov      rax, qword ptr [rsp + 432]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 440
    pop      rbx
    pop      rsi
    ret
L_do_coordinator_is_busy:
    mov      ebx, ecx
    mov      rcx, qword ptr [win_coordinator]
    call     coordinator_is_busy
    test     al, al
    jne      L_branch
    cmp      byte ptr [win_exiting], 0
    jne      L_branch
    mov      byte ptr [win_retrieving_keys], 1
    mov      rcx, qword ptr [win_coordinator]
    call     coordinator_is_busy
    mov      ecx, eax
    call     set_busy
    mov      rcx, qword ptr [win_key_search_ring]
    mov      dl, 1
    call     ui_spinner_set
    mov      rcx, qword ptr [win_key_search_status]
    lea      rdx, [s_looking_in_this_pc_s_application_settings]
    call     set_text
    mov      ecx, 30148
    call     xalloc
    mov      rsi, rax
    mov      byte ptr [rax], bl
    lea      rdx, [rax + 6]
    mov      rcx, qword ptr [win_radarr_url]
    mov      r8d, URL_CHARS
    mov      r9b, 1
    call     get_text
    lea      rdx, [rsi + 4174]
    mov      rcx, qword ptr [win_sonarr_url]
    mov      r8d, URL_CHARS
    mov      r9b, 1
    call     get_text
    lea      rdx, [rsi + 8342]
    mov      rcx, qword ptr [win_radarr_key]
    mov      r8d, KEY_CHARS
    xor      r9d, r9d
    call     get_text
    lea      rdx, [rsi + 10542]
    mov      rcx, qword ptr [win_sonarr_key]
    mov      r8d, KEY_CHARS
    xor      r9d, r9d
    call     get_text
    lea      rdx, [rsi + 12742]
    mov      rcx, qword ptr [win_pulsarr_key]
    mov      r8d, KEY_CHARS
    xor      r9d, r9d
    call     get_text
    lea      rcx, [discovery_thread]
    mov      r8d, 30148
    mov      rdx, rsi
    call     start_thread
    test     al, al
    jne      L_branch
    mov      byte ptr [win_retrieving_keys], 0
    mov      rcx, qword ptr [win_key_search_ring]
    xor      edx, edx
    call     ui_spinner_set
    mov      rcx, qword ptr [win_coordinator]
    call     coordinator_is_busy
    mov      ecx, eax
    call     set_busy
    test     bl, bl
    jne      L_do_set_text
    call     app_is_development
    test     al, al
    jne      L_do_set_text
    lea      rcx, [rsp + 32]
    mov      edx, 200
    call     startup_state
    mov      esi, eax
    xor      r8d, r8d
    cmp      eax, 1
    sete     r8b
    mov      rcx, qword ptr [win_startup]
    mov      edx, 241
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    cmp      esi, 2
    jne      L_do_set_text
    mov      rcx, qword ptr [win_settings_status]
    lea      rdx, [rsp + 32]
    call     set_text
L_do_set_text:
    mov      rcx, qword ptr [win_key_search_status]
    lea      rdx, [s_windows_could_not_start_the_search_try_again]
    call     set_text
    jmp      L_branch
L_cookie_error:
    mov      rcx, qword ptr [rsp + 432]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
refresh_detected_setup ENDP

; main_window_show(void)
main_window_show PROC
    mov      rcx, qword ptr [win_window]
    test     rcx, rcx
    je       L_return
    mov      edx, WM_APP_SHOW
    xor      r8d, r8d
    xor      r9d, r9d
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      qword ptr [__imp_PostMessageW]
L_return:
    ret
main_window_show ENDP

; main_window_handle_message(MSG *message) -> bool
main_window_handle_message PROC FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 104
    .endprolog
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 96], rax
    mov      rcx, qword ptr [win_window]
    test     rcx, rcx
    je       L_next
    ; The wheel scrolls the open tab wherever the pointer is, unless a drop-down list is open under it.
    cmp      dword ptr [rsi + 8], 522
    jne      L_do_IsDialogMessageW
    mov      rdx, qword ptr [rsi]
    call     qword ptr [__imp_IsChild]
    test     eax, eax
    je       L_do_IsDialogMessageW
    xorps    xmm0, xmm0
    lea      rdi, [rsp + 32]
    movaps   xmmword ptr [rdi + 48], xmm0
    movaps   xmmword ptr [rdi + 32], xmm0
    movaps   xmmword ptr [rdi + 16], xmm0
    movaps   xmmword ptr [rdi], xmm0
    mov      rcx, qword ptr [rsi]
    mov      rdx, rdi
    mov      r8d, 32
    call     qword ptr [__imp_GetClassNameW]
    lea      rdx, [s_combobox]
    mov      rcx, rdi
    call     wide_icompare
    test     eax, eax
    jne      L_do_IsDialogMessageW
    mov      rcx, qword ptr [rsi]
    mov      edx, 343
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    test     rax, rax
    jne      L_do_IsDialogMessageW
    lea      rax, [win_instance]
    movsxd   rcx, dword ptr [win_tab]
    imul     rcx, rcx, 10272
    mov      rax, qword ptr [rcx + rax + 6752]
    mov      qword ptr [rsi], rax
L_do_IsDialogMessageW:
    mov      rcx, qword ptr [win_window]
    mov      rdx, rsi
    call     qword ptr [__imp_IsDialogMessageW]
    test     eax, eax
    setne    dil
    cmp      dword ptr [rsi + 8], 256
    jne      L_branch
    mov      rax, qword ptr [rsi + 16]
    lea      rcx, [rax - 37]
    cmp      rcx, 4
    jb       L_do_GetFocus
    cmp      rax, 9
    jne      L_branch
L_do_GetFocus:
    call     qword ptr [__imp_GetFocus]
    mov      rcx, rax
    call     ensure_visible
    jmp      L_branch
L_next:
    xor      edi, edi
L_branch:
    mov      rax, qword ptr [rsp + 96]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, edi
    add      rsp, 104
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 96]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
main_window_handle_message ENDP

; ensure_visible(HWND control)
ensure_visible PROC PRIVATE FRAME
    ; Scrolls the tab so the control with the keyboard focus can be seen.
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 72
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 64], rax
    test     rcx, rcx
    je       L_branch_2
    mov      rsi, rcx
    mov      r15b, 1
    xor      eax, eax
    lea      r12, [win_instance]
    mov      r13, qword ptr [__imp_GetParent]
    lea      rdi, [rsp + 48]
L_branch:
    imul     r14, rax, 10272
    mov      rcx, rsi
    call     r13
    cmp      rax, qword ptr [r14 + r12 + 6752]
    jne      L_loop_int_i_0_i_2_i
    add      r14, r12
    add      r14, 6752
    mov      rcx, rsi
    mov      rdx, rdi
    call     qword ptr [__imp_GetWindowRect]
    mov      rdx, qword ptr [r14]
    xor      ecx, ecx
    mov      r8, rdi
    mov      r9d, 2
    call     qword ptr [__imp_MapWindowPoints]
    mov      rcx, qword ptr [r14]
    lea      rdx, [rsp + 32]
    call     qword ptr [__imp_GetClientRect]
    mov      ebp, dword ptr [rsp + 52]
    mov      ecx, 16
    call     ui_px
    cmp      ebp, eax
    jge      L_do_ui_px
    mov      ebp, dword ptr [rsp + 52]
    add      ebp, dword ptr [r14 + 8]
    mov      ecx, 16
    call     ui_px
    sub      ebp, eax
    jmp      L_do_scroll_panel
L_do_ui_px:
    mov      ebp, dword ptr [rsp + 60]
    mov      ebx, dword ptr [rsp + 44]
    mov      ecx, 16
    call     ui_px
    sub      ebx, eax
    cmp      ebp, ebx
    jle      L_loop_int_i_0_i_2_i
    mov      ebx, dword ptr [rsp + 60]
    add      ebx, dword ptr [r14 + 8]
    sub      ebx, dword ptr [rsp + 44]
    mov      ecx, 16
    call     ui_px
    mov      ebp, eax
    add      ebp, ebx
L_do_scroll_panel:
    mov      rcx, r14
    mov      edx, ebp
    call     scroll_panel
L_loop_int_i_0_i_2_i:
    mov      eax, 1
    test     r15b, 1
    mov      r15d, 0
    jne      L_branch
L_branch_2:
    mov      rax, qword ptr [rsp + 64]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 72
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 64]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
ensure_visible ENDP

; main_window_shutdown(void)
main_window_shutdown PROC
    jmp      ui_shutdown
main_window_shutdown ENDP

; hide_to_tray(void)
hide_to_tray PROC PRIVATE
    cmp      byte ptr [win_hidden_to_tray], 0
    jne      L_return
    cmp      byte ptr [win_tray+20], 0
    je       L_return
    mov      byte ptr [win_hidden_to_tray], 1
    mov      rcx, qword ptr [win_window]
    xor      edx, edx
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      qword ptr [__imp_ShowWindow]
L_return:
    ret
hide_to_tray ENDP

; paint_window(void)
paint_window PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 200
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 192], rax
    mov      rcx, qword ptr [win_window]
    lea      rbx, [rsp + 120]
    mov      rdx, rbx
    call     qword ptr [__imp_BeginPaint]
    mov      esi, dword ptr [rbx + 20]
    mov      edi, dword ptr [rbx + 24]
    sub      esi, dword ptr [rbx + 12]
    sub      edi, dword ptr [rbx + 16]
    mov      rbx, rax
    test     esi, esi
    setle    al
    test     edi, edi
    setle    dl
    or       dl, al
    mov      rcx, qword ptr [win_window]
    cmp      dl, 1
    jne      L_do_GetClientRect
    lea      rdx, [rsp + 120]
    jmp      L_do_EndPaint
L_do_GetClientRect:
    lea      r13, [rsp + 132]
    lea      rdx, [rsp + 104]
    call     qword ptr [__imp_GetClientRect]
    mov      rcx, rbx
    call     qword ptr [__imp_CreateCompatibleDC]
    mov      r14, rax
    mov      rcx, rbx
    mov      edx, esi
    mov      r8d, edi
    call     qword ptr [__imp_CreateCompatibleBitmap]
    mov      r15, rax
    mov      rcx, r14
    mov      rdx, rax
    call     qword ptr [__imp_SelectObject]
    mov      qword ptr [rsp + 80], rax
    xor      r8d, r8d
    sub      r8d, dword ptr [r13 + 4]
    xor      edx, edx
    sub      edx, dword ptr [r13]
    mov      rcx, r14
    xor      r9d, r9d
    call     qword ptr [__imp_SetViewportOrgEx]
    xor      ecx, ecx
    call     ui_surface_brush
    mov      rcx, r14
    mov      rdx, r13
    mov      r8, rax
    call     qword ptr [__imp_FillRect]
    mov      ecx, 32
    call     ui_px
    mov      ebp, eax
    mov      ecx, 28
    call     ui_px
    mov      r12d, eax
    mov      ecx, 52
    call     ui_px
    lea      ecx, [rax + rbp]
    cmp      dword ptr [r13], ecx
    jge      L_do_ui_px
    cmp      dword ptr [rsp + 140], ebp
    jle      L_do_ui_px
    lea      ecx, [rax + r12]
    cmp      dword ptr [rsp + 136], ecx
    jge      L_do_ui_px
    cmp      dword ptr [rsp + 144], r12d
    jle      L_do_ui_px
    mov      rcx, r14
    mov      edx, ebp
    mov      r8d, r12d
    mov      r9d, eax
    call     ui_logo
L_do_ui_px:
    mov      ecx, 12
    call     ui_px
    mov      r12d, eax
    mov      ecx, 2
    call     ui_line_height
    lea      r13, [rsp + 88]
    xor      ebp, ebp
    mov      dword ptr [r13], ebp
    mov      ecx, dword ptr [rsp + 112]
    mov      edx, dword ptr [rsp + 116]
    lea      eax, [rax + 2*r12]
    mov      r8d, edx
    sub      r8d, eax
    mov      dword ptr [r13 + 4], r8d
    mov      dword ptr [r13 + 8], ecx
    neg      eax
    add      eax, edx
    inc      eax
    mov      dword ptr [r13 + 12], eax
    call     ui_stroke_brush
    mov      rcx, r14
    mov      rdx, r13
    mov      r8, rax
    call     qword ptr [__imp_FillRect]
    mov      rcx, r14
    xor      edx, edx
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_SetViewportOrgEx]
    lea      r12, [rsp + 120]
    mov      edx, dword ptr [r12 + 12]
    mov      r8d, dword ptr [r12 + 16]
    mov      dword ptr [rsp + 56], ebp
    mov      dword ptr [rsp + 48], ebp
    mov      qword ptr [rsp + 40], r14
    mov      dword ptr [rsp + 32], edi
    mov      dword ptr [rsp + 64], 13369376
    mov      rcx, rbx
    mov      r9d, esi
    call     qword ptr [__imp_BitBlt]
    mov      rcx, r14
    mov      rdx, qword ptr [rsp + 80]
    call     qword ptr [__imp_SelectObject]
    mov      rcx, r15
    call     qword ptr [__imp_DeleteObject]
    mov      rcx, r14
    call     qword ptr [__imp_DeleteDC]
    mov      rcx, qword ptr [win_window]
    mov      rdx, r12
L_do_EndPaint:
    call     qword ptr [__imp_EndPaint]
    mov      rax, qword ptr [rsp + 192]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 200
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 192]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
paint_window ENDP

; on_command(int id, int code, HWND control)
on_command PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 2264
    .endprolog
    mov      r9, r8
    mov      esi, ecx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2256], rax
    lea      eax, [rsi - 200]
    cmp      eax, 5
    setae    al
    test     edx, edx
    setne    cl
    or       cl, al
    jne      L_test_id_id_monitor_id_id_moni
    mov      rcx, r9
    mov      edx, 240
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    mov      ecx, esi
    imul     rcx, rcx, 2536
    cmp      rax, 1
    lea      rax, [win_instance]
    mov      rax, qword ptr [rcx + rax - 479832]
    sete     byte ptr [rax + 4]
    jmp      L_test_id_id_schedule_timing_id
L_test_id_id_monitor_id_id_moni:
    mov      r8d, edx
    test     edx, edx
    setne    al
    lea      ecx, [rsi - 210]
    cmp      ecx, 5
    setae    cl
    or       cl, al
    jne      L_test_id_id_monitor_id_id_moni_2
    mov      rcx, r9
    mov      edx, 240
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    mov      ecx, esi
    imul     rcx, rcx, 2536
    cmp      rax, 1
    lea      rax, [win_instance]
    mov      rax, qword ptr [rcx + rax - 505192]
    sete     byte ptr [rax + 5]
    jmp      L_test_id_id_schedule_timing_id
L_test_id_id_monitor_id_id_moni_2:
    test     r8d, r8d
    setne    al
    lea      ecx, [rsi - 220]
    cmp      ecx, 5
    setae    cl
    or       cl, al
    jne      L_test_id_id_schedule_timing_id_2
    mov      rcx, r9
    mov      edx, 240
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    mov      ecx, esi
    imul     rcx, rcx, 2536
    cmp      rax, 1
    lea      rax, [win_instance]
    mov      rax, qword ptr [rcx + rax - 530552]
    sete     byte ptr [rax + PROGRAM_WAIT]
L_test_id_id_schedule_timing_id:
    mov      rax, qword ptr [rsp + 2256]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 2264
    pop      rdi
    pop      rsi
    jmp      preference_changed
L_test_id_id_schedule_timing_id_2:
    lea      edx, [rsi - 240]
    cmp      edx, 13
    ja       L_test_id_id_app_update_timing
    mov      rax, qword ptr [rsp + 2256]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    lea      rcx, [win_schedule_timing]
    jmp      L_test_code_en_setfocus_code_en
L_test_id_id_app_update_timing:
    lea      edx, [rsi - 270]
    cmp      edx, 13
    ja       L_test_code_en_setfocus_code_en_2
    mov      rax, qword ptr [rsp + 2256]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    lea      rcx, [win_app_update_timing]
L_test_code_en_setfocus_code_en:
    add      rsp, 2264
    pop      rdi
    pop      rsi
    jmp      on_timing_command
L_test_code_en_setfocus_code_en_2:
    ; Text boxes repaint their frame when the keyboard focus enters or leaves.
    cmp      r8d, 512
    je       L_branch
    cmp      r8d, 256
    jne      L_branch_2
L_branch:
    movzx    eax, si
    add      eax, -100
    cmp      eax, 30
    ja       L_branch_4
    lea      rcx, [on_command_dispatch]
    movsxd   rax, dword ptr [rcx + 4*rax]
    add      rax, rcx
    jmp      rax
L_do_GetParent:
    mov      rcx, r9
    call     qword ptr [__imp_GetParent]
    mov      rcx, qword ptr [rsp + 2256]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    mov      rcx, rax
    xor      edx, edx
    xor      r8d, r8d
    add      rsp, 2264
    pop      rdi
    pop      rsi
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      qword ptr [__imp_InvalidateRect]
L_branch_2:
    movzx    eax, si
    add      eax, -100
    cmp      eax, 30
    ja       L_branch_4
    lea      rcx, [on_command_dispatch_1]
    movsxd   rax, dword ptr [rcx + 4*rax]
    add      rax, rcx
    jmp      rax
L_test_id_id_monitor_id_id_moni_3:
    test     r8d, r8d
    je       L_test_id_id_schedule_timing_id
    jmp      L_branch_4
L_case_id_exit:
    mov      rax, qword ptr [rsp + 2256]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 2264
    pop      rdi
    pop      rsi
    jmp      request_exit
L_case_id_install:
    mov      rax, qword ptr [rsp + 2256]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      cl, 1
    jmp      L_test_code_bn_clicked_w_initia
L_case_id_check:
    mov      rax, qword ptr [rsp + 2256]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    xor      ecx, ecx
L_test_code_bn_clicked_w_initia:
    add      rsp, 2264
    pop      rdi
    pop      rsi
    jmp      run_updates
L_do_save_preferences:
    test     r8d, r8d
    jne      L_branch_4
    cmp      byte ptr [win_initializing], 0
    jne      L_branch_4
    xor      ecx, ecx
    xor      edx, edx
    call     save_preferences
    call     refresh_app_update_controls
    cmp      byte ptr [win_app_update_busy], 1
    jne      L_do_time_now
    cmp      byte ptr [win_install_automatic], 0
    je       L_do_time_now
    mov      rcx, qword ptr [win_settings]
    mov      dl, 1
    call     self_update_may_install
    test     al, al
    jne      L_do_time_now
    mov      byte ptr [win_install_canceled], 1
L_do_time_now:
    ; Turning on automatic install acts on an update that was already found.
    cmp      byte ptr [win_has_app_update], 1
    jne      L_branch_4
    mov      rax, qword ptr [win_settings]
    cmp      byte ptr [rax + 112], 1
    jne      L_branch_4
    cmp      byte ptr [rax + 113], 1
    jne      L_branch_4
    call     time_now
    mov      qword ptr [win_next_app_update_attempt], rax
    jmp      L_branch_4
L_do_coordinator_is_busy:
    mov      rcx, qword ptr [win_coordinator]
    call     coordinator_is_busy
    test     al, al
    jne      L_branch_4
    mov      cl, 1
    xor      edx, edx
    call     save_preferences
    test     al, al
    je       L_branch_4
    mov      cl, byte ptr [win_hidden_to_tray]
    lea      rdx, [rsp + 56]
    mov      r8d, 1024
    call     restart_elevated
    test     al, al
    je       L_do_show_notice
    call     close_window
    jmp      L_branch_4
L_case_id_find_pulsarr_key:
    mov      rax, qword ptr [rsp + 2256]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 2264
    pop      rdi
    pop      rsi
    jmp      find_pulsarr_key
L_case_id_pulsarr_key_show:
    mov      rdx, qword ptr [win_pulsarr_key_show]
    mov      rcx, qword ptr [win_pulsarr_key]
    jmp      L_case_id_app_update_check
L_case_id_sonarr_key_show:
    mov      rdx, qword ptr [win_sonarr_key_show]
    mov      rcx, qword ptr [win_sonarr_key]
    jmp      L_case_id_app_update_check
L_case_id_tray_open:
    mov      rax, qword ptr [rsp + 2256]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 2264
    pop      rdi
    pop      rsi
    jmp      show_window
L_test_id_id_monitor_id_id_moni_4:
    test     r8d, r8d
    jne      L_branch_4
    mov      rax, qword ptr [rsp + 2256]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 2264
    pop      rdi
    pop      rsi
    jmp      on_startup_clicked
L_case_id_tab_updates:
    mov      rax, qword ptr [rsp + 2256]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    xor      ecx, ecx
    jmp      L_case_id_find_keys
L_do_save_preferences_2:
    cmp      r8d, 1
    jne      L_branch_4
    cmp      byte ptr [win_initializing], 0
    jne      L_branch_4
    xor      ecx, ecx
    xor      edx, edx
    call     save_preferences
    mov      rax, qword ptr [rsp + 2256]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 2264
    pop      rdi
    pop      rsi
    jmp      apply_theme
L_case_id_tab_settings:
    mov      rax, qword ptr [rsp + 2256]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      ecx, 1
L_case_id_find_keys:
    add      rsp, 2264
    pop      rdi
    pop      rsi
    jmp      select_tab
L_case_id_find_keys_2:
    mov      rax, qword ptr [rsp + 2256]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      cl, 1
    add      rsp, 2264
    pop      rdi
    pop      rsi
    jmp      refresh_detected_setup
L_do_ShellExecuteW:
    mov      r8, qword ptr [win_store]
    mov      rcx, qword ptr [win_window]
    mov      dword ptr [rsp + 40], 1
    mov      qword ptr [rsp + 32], 0
    lea      rdx, [s_open]
    xor      r9d, r9d
    call     qword ptr [__imp_ShellExecuteW]
    cmp      rax, 32
    jg       L_branch_4
    mov      rdx, qword ptr [win_store]
    mov      rax, qword ptr [rsp + 2256]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    lea      rcx, [s_log_folder_could_not_be_opened]
    add      rsp, 2264
    pop      rdi
    pop      rsi
    jmp      show_notice
L_case_id_radarr_key_show:
    mov      rdx, qword ptr [win_radarr_key_show]
    mov      rcx, qword ptr [win_radarr_key]
L_case_id_app_update_check:
    mov      rax, qword ptr [rsp + 2256]
    xor      rax, rsp
    mov      r8, qword ptr [stack_cookie]
    cmp      r8, rax
    jne      L_cookie_error
    add      rsp, 2264
    pop      rdi
    pop      rsi
    jmp      toggle_reveal
L_case_id_app_update_check_2:
    mov      rax, qword ptr [rsp + 2256]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    xor      ecx, ecx
    add      rsp, 2264
    pop      rdi
    pop      rsi
    jmp      check_app_update
L_do_save_preferences_3:
    mov      cl, 1
    mov      dl, 1
    call     save_preferences
    test     al, al
    je       L_branch_4
    mov      rcx, qword ptr [win_coordinator]
    call     coordinator_is_busy
    mov      ecx, eax
    call     set_busy
    mov      rcx, qword ptr [win_settings_status]
    lea      rdx, [s_connection_details_saved_check_for_updates_to_t]
    call     set_text
    mov      rax, qword ptr [rsp + 2256]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    lea      rcx, [s_settings_saved]
    lea      rdx, [s_check_for_updates_to_test_your_connections]
    mov      r8d, 1
    add      rsp, 2264
    pop      rdi
    pop      rsi
    jmp      show_summary
L_case_id_app_update_install:
    mov      rax, qword ptr [rsp + 2256]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    xor      ecx, ecx
    add      rsp, 2264
    pop      rdi
    pop      rsi
    jmp      install_app_update
L_test_code_en_change_w_initial:
    cmp      r8d, 768
    jne      L_branch_4
    cmp      byte ptr [win_initializing], 0
    jne      L_branch_4
    ; Clear the old key as soon as the address changes, before any automatic save or check.
    cmp      esi, 118
    lea      rax, [win_radarr_key]
    lea      rcx, [win_sonarr_key]
    cmove    rcx, rax
    mov      rdi, qword ptr [rcx]
    mov      rcx, rdi
    call     qword ptr [__imp_GetWindowTextLengthW]
    test     eax, eax
    je       L_branch_3
    lea      rdx, [s_empty]
    mov      rcx, rdi
    call     qword ptr [__imp_SetWindowTextW]
L_branch_3:
    cmp      esi, 118
    lea      rax, [win_radarr_key_status]
    lea      rcx, [win_sonarr_key_status]
    cmove    rcx, rax
    mov      rcx, qword ptr [rcx]
    mov      rax, qword ptr [rsp + 2256]
    xor      rax, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rax
    jne      L_cookie_error
    lea      rdx, [s_address_changed_find_the_matching_key_again_or]
    add      rsp, 2264
    pop      rdi
    pop      rsi
    jmp      set_text
L_do_get_text:
    cmp      r8d, 768
    jne      L_branch_4
    cmp      byte ptr [win_initializing], 0
    jne      L_branch_4
    mov      rcx, qword ptr [win_pulsarr_key]
    lea      rsi, [rsp + 56]
    mov      rdx, rsi
    mov      r8d, KEY_CHARS
    mov      r9b, 1
    call     get_text
    mov      rcx, qword ptr [win_settings]
    mov      edx, 4
    call     settings_program
    lea      rcx, [rax + PROGRAM_KEY]
    mov      rdx, rsi
    call     wide_compare
    test     eax, eax
    je       L_do_fill_bytes
    mov      rcx, qword ptr [win_settings]
    mov      edx, 4
    call     settings_program
    lea      rcx, [rax + PROGRAM_KEY]
    lea      r8, [rsp + 56]
    mov      edx, KEY_CHARS
    call     str_copy
    xor      ecx, ecx
    xor      edx, edx
    call     save_preferences
L_do_fill_bytes:
    lea      rcx, [rsp + 56]
    mov      r8d, 2200
    xor      edx, edx
    call     fill_bytes
    jmp      L_branch_4
L_do_show_notice:
    lea      rcx, [s_administrator_restart_could_not_complete]
    lea      rdx, [rsp + 56]
    call     show_notice
L_branch_4:
    mov      rax, qword ptr [rsp + 2256]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 2264
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2256]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
    align 4
on_command_dispatch LABEL DWORD
    dd       L_case_id_check-on_command_dispatch
    dd       L_case_id_install-on_command_dispatch
    dd       L_case_id_tab_updates-on_command_dispatch
    dd       L_case_id_tab_settings-on_command_dispatch
    dd       L_do_ShellExecuteW-on_command_dispatch
    dd       L_test_id_id_monitor_id_id_moni_3-on_command_dispatch
    dd       L_case_id_install-on_command_dispatch
    dd       L_do_GetParent-on_command_dispatch
    dd       L_case_id_pulsarr_key_show-on_command_dispatch
    dd       L_case_id_find_pulsarr_key-on_command_dispatch
    dd       L_do_save_preferences_2-on_command_dispatch
    dd       L_test_id_id_monitor_id_id_moni_3-on_command_dispatch
    dd       L_test_id_id_monitor_id_id_moni_3-on_command_dispatch
    dd       L_test_id_id_monitor_id_id_moni_4-on_command_dispatch
    dd       L_do_save_preferences-on_command_dispatch
    dd       L_do_save_preferences-on_command_dispatch
    dd       L_case_id_app_update_check_2-on_command_dispatch
    dd       L_case_id_app_update_install-on_command_dispatch
    dd       L_do_GetParent-on_command_dispatch
    dd       L_do_GetParent-on_command_dispatch
    dd       L_case_id_radarr_key_show-on_command_dispatch
    dd       L_do_GetParent-on_command_dispatch
    dd       L_do_GetParent-on_command_dispatch
    dd       L_case_id_sonarr_key_show-on_command_dispatch
    dd       L_case_id_find_keys_2-on_command_dispatch
    dd       L_do_save_preferences_3-on_command_dispatch
    dd       L_do_coordinator_is_busy-on_command_dispatch
    dd       L_case_id_exit-on_command_dispatch
    dd       L_case_id_tray_open-on_command_dispatch
    dd       L_case_id_check-on_command_dispatch
    dd       L_case_id_exit-on_command_dispatch
    align 4
on_command_dispatch_1 LABEL DWORD
    dd       L_case_id_check-on_command_dispatch_1
    dd       L_case_id_install-on_command_dispatch_1
    dd       L_case_id_tab_updates-on_command_dispatch_1
    dd       L_case_id_tab_settings-on_command_dispatch_1
    dd       L_do_ShellExecuteW-on_command_dispatch_1
    dd       L_test_id_id_monitor_id_id_moni_3-on_command_dispatch_1
    dd       L_case_id_install-on_command_dispatch_1
    dd       L_do_get_text-on_command_dispatch_1
    dd       L_case_id_pulsarr_key_show-on_command_dispatch_1
    dd       L_case_id_find_pulsarr_key-on_command_dispatch_1
    dd       L_do_save_preferences_2-on_command_dispatch_1
    dd       L_test_id_id_monitor_id_id_moni_3-on_command_dispatch_1
    dd       L_test_id_id_monitor_id_id_moni_3-on_command_dispatch_1
    dd       L_test_id_id_monitor_id_id_moni_4-on_command_dispatch_1
    dd       L_do_save_preferences-on_command_dispatch_1
    dd       L_do_save_preferences-on_command_dispatch_1
    dd       L_case_id_app_update_check_2-on_command_dispatch_1
    dd       L_case_id_app_update_install-on_command_dispatch_1
    dd       L_test_code_en_change_w_initial-on_command_dispatch_1
    dd       L_branch_4-on_command_dispatch_1
    dd       L_case_id_radarr_key_show-on_command_dispatch_1
    dd       L_test_code_en_change_w_initial-on_command_dispatch_1
    dd       L_branch_4-on_command_dispatch_1
    dd       L_case_id_sonarr_key_show-on_command_dispatch_1
    dd       L_case_id_find_keys_2-on_command_dispatch_1
    dd       L_do_save_preferences_3-on_command_dispatch_1
    dd       L_do_coordinator_is_busy-on_command_dispatch_1
    dd       L_case_id_exit-on_command_dispatch_1
    dd       L_case_id_tray_open-on_command_dispatch_1
    dd       L_case_id_check-on_command_dispatch_1
    dd       L_case_id_exit-on_command_dispatch_1
on_command ENDP

; schedule_tick(void)
schedule_tick PROC PRIVATE FRAME
    frame_space 2088
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2080], rax
    cmp      byte ptr [win_exiting], 0
    jne      L_branch
    cmp      byte ptr [win_dialog_open], 0
    jne      L_branch
    call     evaluate_app_update
    cmp      byte ptr [win_exiting], 0
    jne      L_branch
    cmp      byte ptr [win_app_update_busy], 0
    jne      L_branch
    cmp      byte ptr [win_retrieving_keys], 0
    jne      L_branch
    mov      rcx, qword ptr [win_coordinator]
    call     coordinator_is_busy
    test     al, al
    jne      L_branch
    mov      rax, qword ptr [win_store]
    cmp      word ptr [rax + 2048], 0
    jne      L_branch
    mov      rax, qword ptr [win_settings]
    cmp      byte ptr [rax + 38], 1
    jne      L_branch
    mov      rcx, qword ptr [win_coordinator]
    lea      rdx, [rsp + 32]
    mov      r8d, 1024
    call     coordinator_schedule_due
    cmp      eax, 2
    je       L_case_schedule_save_failed
    cmp      eax, 1
    jne      L_do_refresh_schedule_text
    mov      cl, 1
    mov      dl, 1
    call     start_run
    jmp      L_do_refresh_schedule_text
L_case_schedule_save_failed:
    lea      rcx, [s_scheduled_check_could_not_finish]
    lea      rdx, [rsp + 32]
    mov      r8d, 3
    call     show_summary
L_do_refresh_schedule_text:
    call     refresh_schedule_text
L_branch:
    mov      rax, qword ptr [rsp + 2080]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 2088
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2080]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
schedule_tick ENDP

; start_app_installer(void)
start_app_installer PROC PRIVATE FRAME
    frame_space 2104
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2096], rax
    lea      rcx, [win_installer_path]
    call     cancel_app_install
    test     al, al
    jne      L_branch
    mov      r8b, byte ptr [win_install_in_tray]
    lea      rax, [rsp + 48]
    mov      qword ptr [rsp + 32], rax
    mov      qword ptr [rsp + 40], 1024
    lea      rcx, [win_installer_path]
    lea      rdx, [win_app_update+4360]
    lea      r9, [s_global_mediacenterupdater_install]
    call     self_update_prepare
    test     al, al
    je       L_do_app_update_failed
    mov      byte ptr [win_exiting], 1
    lea      rcx, [win_tray]
    call     tray_remove
    mov      rcx, qword ptr [win_window]
    call     qword ptr [__imp_DestroyWindow]
    jmp      L_branch
L_do_app_update_failed:
    lea      rcx, [rsp + 48]
    xor      edx, edx
    call     app_update_failed
L_branch:
    mov      rax, qword ptr [rsp + 2096]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 2104
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2096]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
start_app_installer ENDP

; apply_result(const UpdateResult *result)
apply_result PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      rsi, rcx
    movsxd   rax, dword ptr [rcx]
    imul     rax, rax, 2536
    lea      rcx, [win_instance]
    lea      rdi, [rax + rcx]
    add      rdi, 27368
    mov      eax, dword ptr [rsi + 4]
    mov      dword ptr [rdi + 12], eax
    lea      rbx, [rsi + 8]
    mov      rcx, rbx
    call     str_blank
    test     al, al
    je       L_do_str_copy
    cmp      dword ptr [rsi + 4], 6
    jne      L_do_str_blank
    lea      rbx, [s_not_detected]
L_do_str_copy:
    lea      rcx, [rdi + 16]
    mov      edx, 96
    mov      r8, rbx
    call     str_copy
L_do_str_blank:
    lea      rbx, [rsi + 200]
    mov      rcx, rbx
    call     str_blank
    test     al, al
    jne      L_do_str_copy_2
    lea      rcx, [rdi + 208]
    mov      edx, 96
    mov      r8, rbx
    call     str_copy
L_do_str_copy_2:
    add      rsi, 392
    lea      rcx, [rdi + 400]
    mov      edx, 1024
    mov      r8, rsi
    call     str_copy
    mov      rcx, rdi
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    jmp      refresh_row
apply_result ENDP

; add_activity(const ActivityEntry *entry)
add_activity PROC PRIVATE FRAME
    ; Rotate just the handles. Reformat only the new entry and recycle the oldest row at capacity.
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 56
    movaps   xmmword ptr [rsp + 32], xmm6
    .savexmm128 xmm6, 32
    .endprolog
    mov      rsi, rcx
    mov      eax, dword ptr [win_activity_count]
    cmp      eax, 29
    mov      ecx, 29
    cmovl    ecx, eax
    movsxd   rbx, ecx
    lea      rax, [8*rbx]
    lea      r8, [rax + 2*rax]
    lea      rdi, [win_activity_rows]
    movups   xmm6, xmmword ptr [rdi + r8]
    mov      r14, qword ptr [rdi + r8 + 16]
    lea      rcx, [win_activity_rows+24]
    mov      rdx, rdi
    call     move_bytes
    mov      qword ptr [win_activity_rows+16], r14
    movaps   xmmword ptr [win_activity_rows], xmm6
    mov      rcx, rdi
    mov      rdx, rsi
    call     bind_activity
    inc      ebx
    mov      dword ptr [win_activity_count], ebx
    mov      rcx, qword ptr [win_empty_activity]
    xor      edx, edx
    call     show_control
    movaps   xmm6, xmmword ptr [rsp + 32]
    add      rsp, 56
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    jmp      request_layout
add_activity ENDP

; discovery_finished(DiscoveryJob *job)
discovery_finished PROC PRIVATE FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 2440
    .endprolog
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2432], rax
    cmp      byte ptr [rcx], 0
    jne      L_test_apply_discovered_key_app
    xor      r8d, r8d
    cmp      dword ptr [rsi + 27692], 1
    sete     r8b
    mov      rcx, qword ptr [win_startup]
    mov      edx, 241
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    cmp      dword ptr [rsi + 27692], 2
    jne      L_test_apply_discovered_key_app
    lea      rdx, [rsi + 27696]
    mov      rcx, qword ptr [win_settings_status]
    call     ui_set_text
L_test_apply_discovered_key_app:
    lea      rax, [rsi + 8342]
    lea      rcx, [rsi + 6]
    mov      r10, qword ptr [win_radarr_key_status]
    mov      r9, qword ptr [win_radarr_key]
    mov      r8, qword ptr [win_radarr_url]
    lea      rdx, [rsi + 14942]
    xor      edi, edi
    cmp      byte ptr [rsi + 1], 0
    cmove    rdx, rdi
    mov      qword ptr [rsp + 48], rax
    mov      qword ptr [rsp + 40], rcx
    mov      qword ptr [rsp + 32], r10
    mov      ebx, 2
    mov      ecx, 2
    call     apply_discovered_key
    movzx    r14d, al
    lea      rax, [rsi + 10542]
    lea      rcx, [rsi + PROGRAM_KEY]
    mov      r10, qword ptr [win_sonarr_key_status]
    mov      r9, qword ptr [win_sonarr_key]
    mov      r8, qword ptr [win_sonarr_url]
    lea      rdx, [rsi + 19192]
    cmp      byte ptr [rsi + 2], 0
    cmove    rdx, rdi
    mov      qword ptr [rsp + 48], rax
    mov      qword ptr [rsp + 40], rcx
    mov      qword ptr [rsp + 32], r10
    mov      ecx, 3
    call     apply_discovered_key
    lea      edi, [r14 + 1]
    test     al, al
    cmove    edi, r14d
    cmp      byte ptr [rsi + 3], 1
    jne      L_do_info_set
    lea      rdx, [rsi + 12742]
    lea      rcx, [rsi + 23442]
    call     apply_pulsarr_key
    movzx    eax, al
    add      edi, eax
L_do_info_set:
    movzx    eax, byte ptr [rsi + 28096]
    sub      ebx, eax
    lea      r8, [rsi + 28098]
    lea      rcx, [s_this_pc_meets_pulsarr_s_requirement]
    lea      rdx, [s_pulsarr_setup_needs_attention]
    test     eax, eax
    cmovne   rdx, rcx
    lea      rcx, [win_pulsarr_setup]
    mov      r9d, ebx
    call     info_set
    mov      al, byte ptr [rsi + 4]
    mov      byte ptr [win_pulsarr_needs_key], al
    call     refresh_pulsarr_key_panel
    ; Save only the retrieved connections, not other edits still waiting in the form.
    test     edi, edi
    je       L_branch
    mov      rdx, qword ptr [win_settings]
    mov      rcx, qword ptr [win_store]
    lea      r8, [rsp + 384]
    mov      r9d, 1024
    call     store_save
    test     al, al
    je       L_branch_2
    cmp      edi, 1
    jne      L_do_str_fmt
    mov      rcx, qword ptr [win_key_search_status]
    lea      rdx, [s_one_api_key_was_found_filled_in_and_saved_secur]
    jmp      L_do_set_text
L_branch:
    lea      rax, [s_search_finished_no_replacement_keys_were_found]
    cmp      byte ptr [rsi], 0
    lea      rdx, [s_setup_check_finished_any_saved_or_manually_ente]
    cmovne   rdx, rax
    mov      rcx, qword ptr [win_key_search_status]
    jmp      L_do_set_text
L_branch_2:
    mov      rcx, qword ptr [win_key_search_status]
    lea      rdx, [s_the_setup_check_or_saving_could_not_finish_any]
    jmp      L_do_set_text
L_do_str_fmt:
    lea      r8, [s_d_api_keys_were_found_filled_in_and_saved_secur]
    lea      rsi, [rsp + 64]
    mov      edx, 160
    mov      rcx, rsi
    mov      r9d, edi
    call     str_fmt
    mov      rcx, qword ptr [win_key_search_status]
    mov      rdx, rsi
L_do_set_text:
    call     set_text
    mov      byte ptr [win_retrieving_keys], 0
    mov      rcx, qword ptr [win_key_search_ring]
    xor      edx, edx
    call     ui_spinner_set
    mov      rcx, qword ptr [win_coordinator]
    call     coordinator_is_busy
    mov      ecx, eax
    call     set_busy
    mov      rax, qword ptr [rsp + 2432]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 2440
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2432]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
discovery_finished ENDP

; pulsarr_key_finished(PulsarrKeyJob *job)
pulsarr_key_finished PROC PRIVATE FRAME
    frame_space 2088
    .endprolog
    mov      rdx, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2080], rax
    ; Never show database details or key values.
    add      rcx, 2200
    call     apply_pulsarr_key
    test     al, al
    je       L_do_coordinator_is_busy
    mov      rdx, qword ptr [win_settings]
    mov      rcx, qword ptr [win_store]
    lea      r8, [rsp + 32]
    mov      r9d, 1024
    call     store_save
    test     al, al
    jne      L_do_coordinator_is_busy
    mov      rcx, qword ptr [win_pulsarr_key_status]
    lea      rdx, [s_the_key_could_not_be_saved_try_find_key_again]
    call     set_text
L_do_coordinator_is_busy:
    mov      byte ptr [win_retrieving_keys], 0
    mov      rcx, qword ptr [win_coordinator]
    call     coordinator_is_busy
    mov      ecx, eax
    call     set_busy
    mov      rax, qword ptr [rsp + 2080]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 2088
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2080]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
pulsarr_key_finished ENDP

; update_check_finished(UpdateCheckJob *job)
update_check_finished PROC PRIVATE FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 4640
    .endprolog
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 4632], rax
    mov      word ptr [win_app_update_busy], 256
    cmp      dword ptr [rcx + 4], 2
    jne      L_do_dto_now
    call     time_now
    mov      rcx, 861C46800h
    add      rcx, rax
    mov      qword ptr [win_next_app_update_attempt], rcx
    lea      rax, [s_it_will_try_again_in_an_hour]
    cmp      byte ptr [rsi], 0
    lea      rcx, [s_empty]
    cmovne   rcx, rax
    lea      r9, [rsi + 4528]
    mov      qword ptr [rsp + 32], rcx
    lea      r8, [s_could_not_check_for_a_new_version_s_s]
    jmp      L_do_str_fmt
L_do_dto_now:
    mov      rbx, qword ptr [win_settings]
    lea      rdi, [rsp + 2264]
    mov      rcx, rdi
    call     dto_now
    mov      rax, qword ptr [rdi + 16]
    mov      qword ptr [rbx + 160], rax
    movups   xmm0, xmmword ptr [rdi]
    movups   xmmword ptr [rbx + 144], xmm0
    mov      rdx, qword ptr [win_settings]
    mov      rcx, qword ptr [win_store]
    lea      r8, [rsp + 56]
    mov      r9d, 1024
    call     store_save
    cmp      dword ptr [rsi + 4], 1
    sete     bl
    jne      L_do_time_now
    mov      bpl, 1
    cmp      byte ptr [win_has_app_update], 1
    jne      L_do_copy_bytes
    lea      rdx, [rsi + 8]
    lea      rcx, [win_app_update]
    call     wide_compare
    test     eax, eax
    setne    bpl
L_do_copy_bytes:
    mov      byte ptr [win_has_app_update], bl
    lea      rdi, [rsi + 8]
    lea      rcx, [win_app_update]
    mov      r8d, 4520
    mov      rdx, rdi
    call     copy_bytes
    call     self_update_is_installed_copy
    mov      ebx, eax
    lea      rax, [s_app_version]
    mov      qword ptr [rsp + 32], rax
    lea      r8, [s_version_s_is_available_you_have_s]
    lea      r14, [rsp + 2264]
    mov      edx, 1184
    mov      rcx, r14
    mov      r9, rdi
    call     str_fmt
    mov      rcx, qword ptr [win_app_update_status]
    mov      rdx, r14
    call     set_text
    test     bpl, bpl
    je       L_do_refresh_app_update_controls
    lea      r8, [s_version_s_is_available]
    lea      r14, [rsp + 2264]
    mov      edx, 1184
    mov      rcx, r14
    mov      r9, rdi
    call     str_fmt
    mov      rcx, r14
    xor      edx, edx
    call     log_app_activity
    cmp      byte ptr [rsi], 1
    jne      L_test_installed
    mov      rax, qword ptr [win_settings]
    test     byte ptr [rax + 113], bl
    jne      L_do_refresh_app_update_controls
L_test_installed:
    test     bl, bl
    je       L_next
    mov      qword ptr [rsp + 32], rdi
    lea      r8, [s_version_s_is_ready_open_settings_and_choose_ins]
    jmp      L_do_str_fmt_2
L_do_time_now:
    mov      byte ptr [win_has_app_update], bl
    call     time_now
    lea      rdi, [rsp + 2104]
    mov      qword ptr [rsp + 32], rdi
    mov      qword ptr [rsp + 40], 80
    lea      rdx, [s_mmm_d]
    lea      r8, [s_at]
    lea      r9, [s_h_mm_tt]
    mov      rcx, rax
    call     time_format_local
    mov      qword ptr [rsp + 32], rdi
    lea      r8, [s_you_have_the_latest_version_s_checked_s]
    lea      r9, [s_app_version]
L_do_str_fmt:
    lea      rdi, [rsp + 2264]
    mov      edx, 1184
    mov      rcx, rdi
    call     str_fmt
    mov      rcx, qword ptr [win_app_update_status]
    mov      rdx, rdi
    call     set_text
L_do_refresh_app_update_controls:
    call     refresh_app_update_controls
    cmp      byte ptr [rsi], 1
    jne      L_branch
    call     maybe_install_app_update
L_branch:
    mov      rax, qword ptr [rsp + 4632]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 4640
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_next:
    lea      r8, [s_version_s_is_ready_open_settings_and_choose_ope]
L_do_str_fmt_2:
    lea      rcx, [rsp + 2264]
    mov      edx, 1184
    mov      r9, rdi
    call     str_fmt
    lea      rcx, [s_a_new_version_of_media_center_updater_is_availa]
    lea      rdx, [rsp + 2264]
    xor      r8d, r8d
    call     show_summary
    jmp      L_do_refresh_app_update_controls
L_cookie_error:
    mov      rcx, qword ptr [rsp + 4632]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
update_check_finished ENDP

; update_download_finished(UpdateDownloadJob *job)
update_download_finished PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 552
    .endprolog
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 544], rax
    lea      rdi, [rcx + 6570]
    mov      rcx, rdi
    call     cancel_app_install
    test     al, al
    je       L_do_coordinator_is_busy
L_branch:
    mov      rax, qword ptr [rsp + 544]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 552
    pop      rdi
    pop      rsi
    ret
L_do_coordinator_is_busy:
    cmp      byte ptr [rsi + 1], 0
    je       L_branch_2
    mov      rcx, qword ptr [win_coordinator]
    call     coordinator_is_busy
    test     al, al
    je       L_do_str_copy
    ; An app update started during the download. Try again once it has finished.
    call     time_now
    mov      ecx, 0B2D05E00h
    add      rcx, rax
    mov      qword ptr [win_next_app_update_attempt], rcx
    lea      r8, [s_version_s_is_downloaded_it_will_install_after_t]
    lea      r9, [win_app_update]
    lea      rsi, [rsp + 32]
    mov      edx, 256
    mov      rcx, rsi
    call     str_fmt
    mov      rcx, qword ptr [win_app_update_status]
    mov      rdx, rsi
    call     set_text
    mov      byte ptr [win_app_update_busy], 0
    call     refresh_app_update_controls
    jmp      L_branch
L_branch_2:
    mov      dl, byte ptr [rsi]
    mov      rax, qword ptr [rsp + 544]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsi, 8618
    mov      rcx, rsi
    add      rsp, 552
    pop      rdi
    pop      rsi
    jmp      app_update_failed
L_do_str_copy:
    lea      rcx, [win_installer_path]
    mov      edx, 1024
    mov      r8, rdi
    call     str_copy
    mov      al, byte ptr [win_hidden_to_tray]
    mov      byte ptr [win_install_in_tray], al
    lea      r8, [s_installing_version_s_media_center_updater_will]
    lea      r9, [win_app_update]
    lea      rsi, [rsp + 32]
    mov      edx, 256
    mov      rcx, rsi
    call     str_fmt
    mov      rcx, rsi
    xor      edx, edx
    call     log_app_activity
    cmp      byte ptr [win_install_in_tray], 1
    jne      L_do_str_fmt
    call     start_app_installer
    jmp      L_branch
L_do_str_fmt:
    ; Give the user a moment to read what is about to happen before the window closes.
    lea      r8, [s_installing_version_s_media_center_updater_will_2]
    lea      rsi, [win_app_update]
    lea      rdi, [rsp + 32]
    mov      edx, 256
    mov      rcx, rdi
    mov      r9, rsi
    call     str_fmt
    mov      rcx, qword ptr [win_app_update_status]
    mov      rdx, rdi
    call     set_text
    lea      r8, [s_installing_version_s]
    mov      edx, 256
    mov      rcx, rdi
    mov      r9, rsi
    call     str_fmt
    lea      rdx, [s_media_center_updater_will_close_in_a_moment_a_s]
    mov      rcx, rdi
    xor      r8d, r8d
    call     show_summary
    mov      rcx, qword ptr [win_window]
    mov      edx, 2
    mov      r8d, 2000
    xor      r9d, r9d
    call     qword ptr [__imp_SetTimer]
    jmp      L_branch
L_cookie_error:
    mov      rcx, qword ptr [rsp + 544]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
update_download_finished ENDP

; show_window(void)
show_window PROC PRIVATE FRAME
    frame_space 40
    .endprolog
    mov      rcx, qword ptr [win_window]
    mov      edx, 5
    call     qword ptr [__imp_ShowWindow]
    mov      rcx, qword ptr [win_window]
    call     qword ptr [__imp_IsIconic]
    test     eax, eax
    je       L_do_SetForegroundWindow
    mov      rcx, qword ptr [win_window]
    mov      edx, 9
    call     qword ptr [__imp_ShowWindow]
L_do_SetForegroundWindow:
    mov      rcx, qword ptr [win_window]
    call     qword ptr [__imp_SetForegroundWindow]
    mov      byte ptr [win_hidden_to_tray], 0
    add      rsp, 40
    ret
show_window ENDP

; show_tray_menu(void)
show_tray_menu PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 72
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 64], rax
    call     qword ptr [__imp_CreatePopupMenu]
    mov      rsi, rax
    lea      r9, [s_open_media_center_updater]
    mov      rdi, qword ptr [__imp_AppendMenuW]
    mov      r8d, ID_TRAY_OPEN
    mov      rcx, rax
    xor      edx, edx
    call     rdi
    lea      r9, [s_check_for_updates_now]
    mov      r8d, ID_TRAY_CHECK
    mov      rcx, rsi
    xor      edx, edx
    call     rdi
    mov      rcx, rsi
    mov      edx, 2048
    xor      r8d, r8d
    xor      r9d, r9d
    call     rdi
    lea      r9, [s_exit]
    mov      r8d, ID_TRAY_EXIT
    mov      rcx, rsi
    xor      edx, edx
    call     rdi
    mov      rcx, rsi
    mov      edx, ID_TRAY_OPEN
    xor      r8d, r8d
    call     qword ptr [__imp_SetMenuDefaultItem]
    lea      rdi, [rsp + 56]
    mov      rcx, rdi
    call     qword ptr [__imp_GetCursorPos]
    ; Without this the menu does not close when the user clicks elsewhere.
    mov      rcx, qword ptr [win_window]
    call     qword ptr [__imp_SetForegroundWindow]
    mov      rax, qword ptr [win_window]
    mov      r8d, dword ptr [rdi]
    mov      r9d, dword ptr [rdi + 4]
    mov      qword ptr [rsp + 40], rax
    mov      qword ptr [rsp + 48], 0
    mov      dword ptr [rsp + 32], 0
    mov      rcx, rsi
    mov      edx, 34
    call     qword ptr [__imp_TrackPopupMenu]
    mov      rcx, qword ptr [win_window]
    xor      edx, edx
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_PostMessageW]
    mov      rcx, rsi
    call     qword ptr [__imp_DestroyMenu]
    mov      rax, qword ptr [rsp + 64]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 72
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 64]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
show_tray_menu ENDP

; on_close(void)
on_close PROC PRIVATE FRAME
    frame_space 40
    .endprolog
    cmp      byte ptr [win_exiting], 1
    jne      L_do_coordinator_is_busy
    mov      rcx, qword ptr [win_window]
    add      rsp, 40
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      qword ptr [__imp_DestroyWindow]
L_do_coordinator_is_busy:
    mov      rax, qword ptr [win_settings]
    cmp      byte ptr [rax + 36], 1
    jne      L_branch
    cmp      byte ptr [win_tray+20], 0
    je       L_branch
    mov      rcx, qword ptr [win_coordinator]
    call     coordinator_is_busy
    test     al, al
    jne      L_test_w_hidden_to_tray_w_tray
    mov      rax, qword ptr [win_store]
    cmp      word ptr [rax + 2048], 0
    jne      L_test_w_hidden_to_tray_w_tray
    mov      cl, 1
    xor      edx, edx
    call     save_preferences
L_test_w_hidden_to_tray_w_tray:
    cmp      byte ptr [win_hidden_to_tray], 0
    jne      L_return
    cmp      byte ptr [win_tray+20], 0
    je       L_return
    mov      byte ptr [win_hidden_to_tray], 1
    mov      rcx, qword ptr [win_window]
    xor      edx, edx
    add      rsp, 40
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      qword ptr [__imp_ShowWindow]
L_branch:
    add      rsp, 40
    jmp      request_exit
L_return:
    add      rsp, 40
    ret
on_close ENDP

; preference_changed(void)
preference_changed PROC PRIVATE FRAME
    frame_space 40
    .endprolog
    cmp      byte ptr [win_initializing], 0
    je       L_do_save_preferences
    add      rsp, 40
    ret
L_do_save_preferences:
    xor      ecx, ecx
    xor      edx, edx
    call     save_preferences
    nop
    add      rsp, 40
    jmp      refresh_preferences
preference_changed ENDP

; on_timing_command(const TimingControls *controls, int which, int code, HWND control)
on_timing_command PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      rdi, r9
    mov      ebx, r8d
    mov      rsi, rcx
    cmp      edx, 6
    ja       L_do_selected_days
    mov      eax, edx
    lea      rcx, [on_timing_command_dispatch]
    movsxd   rax, dword ptr [rcx + 4*rax]
    add      rax, rcx
    jmp      rax
L_test_code_cbn_selchange:
    cmp      ebx, 1
    jne      L_return
L_test_code_en_change:
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    jmp      preference_changed
L_test_code_en_change_2:
    cmp      ebx, 256
    je       L_do_GetParent
    cmp      ebx, 512
    je       L_do_GetParent
    cmp      ebx, 768
    je       L_test_code_en_change
    jmp      L_return
L_do_selected_days:
    test     ebx, ebx
    jne      L_return
    ; With no days chosen it would never come round, so the last day stays checked.
    mov      rcx, rsi
    call     selected_days
    test     eax, eax
    jne      L_test_code_en_change
    mov      r8d, 1
    mov      rcx, rdi
    mov      edx, 241
    xor      r9d, r9d
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      qword ptr [__imp_SendMessageW]
L_case_timing_interval_up:
    mov      rcx, rsi
    mov      edx, 1
    jmp      L_branch
L_do_preference_changed:
    cmp      ebx, 1
    jne      L_return
    cmp      byte ptr [win_initializing], 0
    jne      L_return
    ; The number stays unless the new unit does not allow it: 5 hours becomes 15 minutes, not 5.
    call     preference_changed
    jmp      L_branch_2
L_case_timing_interval_down:
    mov      rcx, rsi
    mov      edx, -1
L_branch:
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    jmp      change_interval
L_do_GetParent:
    ; The box repaints its frame when the keyboard focus enters or leaves.
    mov      rcx, rdi
    call     qword ptr [__imp_GetParent]
    mov      rcx, rax
    xor      edx, edx
    xor      r8d, r8d
    call     qword ptr [__imp_InvalidateRect]
    ; Typing is saved as it happens; leaving the box shows the number that was kept.
    cmp      ebx, 512
    jne      L_return
    cmp      byte ptr [win_initializing], 0
    jne      L_return
L_branch_2:
    mov      rcx, rsi
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    jmp      show_interval
L_return:
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    ret
    align 4
on_timing_command_dispatch LABEL DWORD
    dd       L_test_code_cbn_selchange-on_timing_command_dispatch
    dd       L_test_code_en_change_2-on_timing_command_dispatch
    dd       L_case_timing_interval_down-on_timing_command_dispatch
    dd       L_case_timing_interval_up-on_timing_command_dispatch
    dd       L_do_preference_changed-on_timing_command_dispatch
    dd       L_test_code_cbn_selchange-on_timing_command_dispatch
    dd       L_test_code_cbn_selchange-on_timing_command_dispatch
on_timing_command ENDP

; run_updates(bool install)
run_updates PROC PRIVATE FRAME
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      ebx, ecx
    mov      rcx, qword ptr [win_coordinator]
    call     coordinator_is_busy
    test     al, al
    jne      L_return
    cmp      byte ptr [win_retrieving_keys], 0
    jne      L_return
    cmp      byte ptr [win_exiting], 0
    jne      L_return
    cmp      byte ptr [win_app_update_busy], 1
    jne      L_do_save_preferences
    lea      rcx, [s_please_wait]
    lea      rdx, [s_media_center_updater_is_checking_for_or_install]
    xor      r8d, r8d
    jmp      L_branch_2
L_do_save_preferences:
    mov      cl, 1
    xor      edx, edx
    call     save_preferences
    test     al, al
    je       L_return
    mov      rax, qword ptr [win_settings]
    movsxd   rcx, dword ptr [rax + SETTINGS_COUNT]
    test     rcx, rcx
    jle      L_next
    dec      rcx
    add      rax, 172
    xor      edx, edx
    xor      r8d, r8d
L_loop_int_i_0_i_w_settings_pro:
    test     r8b, 1
    je       L_loop_int_i_0_i_w_settings_pro_2
    test     rcx, rcx
    je       L_branch
    inc      rdx
    mov      r8b, 1
    jmp      L_loop_int_i_0_i_w_settings_pro_3
L_loop_int_i_0_i_w_settings_pro_2:
    mov      r8b, byte ptr [rax]
    test     rcx, rcx
    je       L_test_any
    inc      rdx
L_loop_int_i_0_i_w_settings_pro_3:
    dec      rcx
    add      rax, PROGRAM_BYTES
    jmp      L_loop_int_i_0_i_w_settings_pro
L_return:
    add      rsp, 32
    pop      rbx
    ret
L_test_any:
    test     r8b, r8b
    je       L_next
L_branch:
    mov      ecx, ebx
    xor      edx, edx
    add      rsp, 32
    pop      rbx
    jmp      start_run
L_next:
    lea      rcx, [s_choose_an_application]
    lea      rdx, [s_turn_on_monitor_for_at_least_one_app_before_che]
    mov      r8d, 2
L_branch_2:
    add      rsp, 32
    pop      rbx
    jmp      show_summary
run_updates ENDP

; select_tab(int tab)
select_tab PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      esi, ecx
    mov      dword ptr [win_tab], ecx
    lea      rax, [win_instance]
    mov      ecx, ecx
    imul     rcx, rcx, 10272
    cmp      byte ptr [rcx + rax + 6768], 1
    jne      L_do_ui_set_selected
    mov      ecx, esi
    call     layout_panel
L_do_ui_set_selected:
    mov      rcx, qword ptr [win_tabs]
    xor      edi, edi
    xor      ebx, ebx
    test     esi, esi
    sete     dil
    setne    bl
    mov      edx, edi
    call     ui_set_selected
    lea      edx, [rdi + 4*rdi]
    mov      rcx, qword ptr [win_panels]
    mov      rsi, qword ptr [__imp_ShowWindow]
    call     rsi
    mov      rcx, qword ptr [win_tabs+8]
    mov      edx, ebx
    call     ui_set_selected
    lea      edx, [rbx + 4*rbx]
    mov      rcx, qword ptr [win_panels+10272]
    mov      rax, rsi
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      rax
select_tab ENDP

; show_notice(const wchar_t *title, const wchar_t *message)
show_notice PROC PRIVATE FRAME
    frame_space 72
    .endprolog
    cmp      byte ptr [win_dialog_open], 0
    jne      L_return
    mov      r9, rcx
    mov      byte ptr [win_dialog_open], 1
    mov      rcx, qword ptr [win_window]
    mov      qword ptr [rsp + 32], rdx
    mov      qword ptr [rsp + 56], 0
    mov      qword ptr [rsp + 48], 65533
    mov      dword ptr [rsp + 40], 1
    lea      r8, [s_media_center_updater]
    xor      edx, edx
    call     qword ptr [__imp_TaskDialog]
    mov      byte ptr [win_dialog_open], 0
L_return:
    add      rsp, 72
    ret
show_notice ENDP

; set_text(HWND control, const wchar_t *text)
set_text PROC PRIVATE FRAME
    ; Sets a label's text and lays the tab out again only when the text actually changed.
    frame_space 40
    .endprolog
    call     ui_set_text
    test     al, al
    je       L_return
    add      rsp, 40
    jmp      request_layout
L_return:
    add      rsp, 40
    ret
set_text ENDP

; get_text(HWND control, wchar_t *dst, int cap, bool trim)
get_text PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      ebx, r9d
    mov      rsi, rdx
    mov      word ptr [rdx], 0
    call     qword ptr [__imp_GetWindowTextW]
    test     bl, bl
    je       L_return
    mov      rcx, rsi
    add      rsp, 40
    pop      rbx
    pop      rsi
    jmp      str_trim
L_return:
    add      rsp, 40
    pop      rbx
    pop      rsi
    ret
get_text ENDP

; toggle_reveal(HWND edit, HWND button)
toggle_reveal PROC PRIVATE FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      rsi, rdx
    mov      rdi, rcx
    mov      r14, qword ptr [__imp_SendMessageW]
    xor      ebx, ebx
    mov      edx, 210
    xor      r8d, r8d
    xor      r9d, r9d
    call     r14
    test     rax, rax
    mov      r8d, 9679
    cmovne   r8, rbx
    lea      rax, [s_show]
    lea      rbx, [s_hide]
    cmove    rbx, rax
    mov      rcx, rdi
    mov      edx, 204
    xor      r9d, r9d
    call     r14
    mov      rcx, rdi
    xor      edx, edx
    mov      r8d, 1
    call     qword ptr [__imp_InvalidateRect]
    mov      rcx, rsi
    mov      rdx, rbx
    add      rsp, 40
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    jmp      set_text
toggle_reveal ENDP

; find_pulsarr_key(void)
find_pulsarr_key PROC PRIVATE FRAME
    push_nv  rsi
    frame_space 32
    .endprolog
    cmp      byte ptr [win_retrieving_keys], 0
    je       L_do_coordinator_is_busy
L_return:
    add      rsp, 32
    pop      rsi
    ret
L_do_coordinator_is_busy:
    mov      rcx, qword ptr [win_coordinator]
    call     coordinator_is_busy
    test     al, al
    jne      L_return
    cmp      byte ptr [win_exiting], 0
    jne      L_return
    mov      byte ptr [win_retrieving_keys], 1
    mov      rcx, qword ptr [win_coordinator]
    call     coordinator_is_busy
    mov      ecx, eax
    call     set_busy
    mov      rcx, qword ptr [win_pulsarr_key_status]
    lea      rdx, [s_looking_in_pulsarr_s_database_on_this_pc]
    call     set_text
    mov      ecx, 6450
    call     xalloc
    mov      rsi, rax
    mov      rcx, qword ptr [win_pulsarr_key]
    mov      rdx, rax
    mov      r8d, KEY_CHARS
    xor      r9d, r9d
    call     get_text
    lea      rcx, [pulsarr_key_thread]
    mov      r8d, 6450
    mov      rdx, rsi
    call     start_thread
    test     al, al
    jne      L_return
    mov      byte ptr [win_retrieving_keys], 0
    mov      rcx, qword ptr [win_coordinator]
    call     coordinator_is_busy
    mov      ecx, eax
    call     set_busy
    mov      rcx, qword ptr [win_pulsarr_key_status]
    lea      rdx, [s_windows_could_not_start_the_search_try_again]
    add      rsp, 32
    pop      rsi
    jmp      set_text
find_pulsarr_key ENDP

; on_startup_clicked(void)
on_startup_clicked PROC PRIVATE FRAME
    push_nv  rsi
    frame_space 4144
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 4136], rax
    mov      rcx, qword ptr [win_startup]
    mov      edx, 240
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    mov      rsi, rax
    cmp      rax, 1
    sete     cl
    lea      rdx, [rsp + 2088]
    mov      r8d, 1024
    call     startup_set
    test     al, al
    je       L_do_startup_state
    cmp      rsi, 1
    lea      rax, [s_media_center_updater_will_start_when_you_sign_i]
    lea      rdx, [s_sign_in_startup_is_off]
    cmove    rdx, rax
    mov      rcx, qword ptr [win_settings_status]
    call     set_text
    jmp      L_branch
L_do_startup_state:
    lea      rcx, [rsp + 40]
    mov      edx, 1024
    call     startup_state
    xor      r8d, r8d
    cmp      eax, 1
    sete     r8b
    mov      rcx, qword ptr [win_startup]
    mov      edx, 241
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    mov      rcx, qword ptr [win_settings_status]
    lea      rsi, [rsp + 2088]
    mov      rdx, rsi
    call     set_text
    lea      rcx, [s_startup_setting_could_not_be_changed]
    mov      rdx, rsi
    call     show_notice
L_branch:
    mov      rax, qword ptr [rsp + 4136]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 4144
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 4136]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
on_startup_clicked ENDP

; refresh_app_update_controls(void)
refresh_app_update_controls PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 704
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 696], rax
    call     self_update_is_installed_copy
    mov      ebx, eax
    test     al, al
    je       L_next
    mov      rcx, qword ptr [win_app_update_check_toggle]
    mov      edx, 240
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    cmp      rax, 1
    sete     sil
    jmp      L_do_enable_control
L_next:
    xor      esi, esi
L_do_enable_control:
    mov      rcx, qword ptr [win_app_update_check_toggle]
    mov      edx, ebx
    call     enable_control
    mov      rcx, qword ptr [win_app_update_install_toggle]
    mov      edx, esi
    call     enable_control
    lea      rcx, [win_app_update_timing]
    mov      edx, esi
    call     enable_timing
    ; Nothing more is looked for once a new version has been found.
    mov      word ptr [rsp + 296], 0
    test     sil, sil
    je       L_test_installed_checking
    cmp      byte ptr [win_has_app_update], 0
    jne      L_test_installed_checking
    call     next_app_update_check
    mov      rsi, rax
    call     time_now
    cmp      rsi, rax
    jle      L_test_next_time_now
    lea      rdi, [rsp + 56]
    mov      qword ptr [rsp + 32], rdi
    mov      qword ptr [rsp + 40], 120
    lea      rdx, [s_ddd_mmm_d]
    lea      r8, [s_at]
    lea      r9, [s_h_mm_tt]
    mov      rcx, rsi
    call     time_format_local
    lea      r8, [s_next_automatic_check_s]
    lea      rcx, [rsp + 296]
    mov      edx, 200
    mov      r9, rdi
    call     str_fmt
    jmp      L_do_set_text
L_test_installed_checking:
    mov      eax, ebx
    not      al
    or       al, sil
    test     al, 1
    jne      L_do_set_text
    lea      r8, [s_automatic_checks_are_off_you_can_still_check_at]
    jmp      L_do_str_copy
L_test_next_time_now:
    lea      r8, [s_next_automatic_check_in_a_moment]
L_do_str_copy:
    lea      rcx, [rsp + 296]
    mov      edx, 200
    call     str_copy
L_do_set_text:
    mov      rcx, qword ptr [win_app_update_next]
    lea      rdx, [rsp + 296]
    call     set_text
    mov      dl, byte ptr [win_app_update_busy]
    xor      dl, 1
    mov      rcx, qword ptr [win_app_update_check]
    call     enable_control
    mov      dl, byte ptr [win_app_update_busy]
    mov      rcx, qword ptr [win_app_update_ring]
    call     ui_spinner_set
    mov      dl, byte ptr [win_has_app_update]
    mov      rcx, qword ptr [win_app_update_install]
    call     show_control
    test     bl, bl
    je       L_test_installed
    cmp      byte ptr [win_has_app_update], 1
    jne      L_next_2
    lea      r8, [s_install_version_s]
    lea      r9, [win_app_update]
    lea      rcx, [rsp + 296]
    mov      edx, 200
    call     str_fmt
    jmp      L_do_set_text_2
L_test_installed:
    lea      r8, [s_open_download_page]
    jmp      L_do_str_copy_2
L_next_2:
    lea      r8, [s_install_update]
L_do_str_copy_2:
    lea      rcx, [rsp + 296]
    mov      edx, 200
    call     str_copy
L_do_set_text_2:
    mov      rcx, qword ptr [win_app_update_install]
    lea      rdx, [rsp + 296]
    call     set_text
    mov      dl, byte ptr [win_app_update_busy]
    xor      bl, 1
    or       bl, dl
    jne      L_do_enable_control_2
    mov      rcx, qword ptr [win_coordinator]
    call     coordinator_is_busy
    mov      edx, eax
    or       dl, byte ptr [win_retrieving_keys]
L_do_enable_control_2:
    not      dl
    mov      rcx, qword ptr [win_app_update_install]
    and      dl, 1
    call     enable_control
    mov      rax, qword ptr [rsp + 696]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 704
    pop      rbx
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 696]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
refresh_app_update_controls ENDP

; check_app_update(bool automatic)
check_app_update PROC PRIVATE FRAME
    push_nv  rbx
    frame_space 32
    .endprolog
    cmp      byte ptr [win_app_update_busy], 0
    jne      L_return
    cmp      byte ptr [win_exiting], 0
    jne      L_return
    mov      ebx, ecx
    mov      byte ptr [win_app_update_busy], 1
    call     refresh_app_update_controls
    mov      rcx, qword ptr [win_app_update_status]
    lea      rdx, [s_checking_for_a_new_version]
    call     set_text
    mov      ecx, 6576
    call     xalloc
    mov      byte ptr [rax], bl
    lea      rcx, [update_check_thread]
    mov      r8d, 6576
    mov      rdx, rax
    call     start_thread
    test     al, al
    je       L_do_time_now
L_return:
    add      rsp, 32
    pop      rbx
    ret
L_do_time_now:
    mov      byte ptr [win_app_update_busy], 0
    call     time_now
    mov      rcx, 861C46800h
    add      rcx, rax
    mov      qword ptr [win_next_app_update_attempt], rcx
    call     refresh_app_update_controls
    mov      rcx, qword ptr [win_app_update_status]
    lea      rdx, [s_windows_could_not_start_the_update_operation_tr]
    add      rsp, 32
    pop      rbx
    jmp      set_text
check_app_update ENDP

; install_app_update(bool automatic)
install_app_update PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 384
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 376], rax
    cmp      byte ptr [win_has_app_update], 1
    jne      L_branch
    cmp      byte ptr [win_app_update_busy], 0
    jne      L_branch
    cmp      byte ptr [win_exiting], 0
    jne      L_branch
    mov      ebx, ecx
    call     self_update_is_installed_copy
    test     al, al
    je       L_do_ShellExecuteW
    mov      rcx, qword ptr [win_coordinator]
    call     coordinator_is_busy
    test     al, al
    jne      L_branch_2
    cmp      byte ptr [win_retrieving_keys], 0
    jne      L_branch_2
    mov      rcx, qword ptr [win_settings]
    mov      edx, ebx
    call     self_update_may_install
    test     al, al
    je       L_branch
    mov      cl, 1
    xor      edx, edx
    call     save_preferences
    test     al, al
    je       L_branch
    mov      byte ptr [win_install_automatic], bl
    mov      byte ptr [win_install_canceled], 0
    mov      byte ptr [win_app_update_busy], 1
    call     refresh_app_update_controls
    lea      r8, [s_downloading_version_s]
    lea      rsi, [win_app_update]
    lea      rdi, [rsp + 56]
    mov      edx, 160
    mov      rcx, rdi
    mov      r9, rsi
    call     str_fmt
    mov      rcx, qword ptr [win_app_update_status]
    mov      rdx, rdi
    call     set_text
    mov      ecx, 10666
    call     xalloc
    mov      rdi, rax
    mov      byte ptr [rax], bl
    lea      rcx, [rax + 2]
    mov      r8d, 4520
    mov      rdx, rsi
    call     copy_bytes
    mov      r8, qword ptr [win_store]
    lea      rcx, [rdi + 4522]
    mov      edx, 1024
    call     str_copy
    lea      rcx, [update_download_thread]
    mov      r8d, 10666
    mov      rdx, rdi
    call     start_thread
    test     al, al
    jne      L_branch
    mov      byte ptr [win_app_update_busy], 0
    call     time_now
    mov      rcx, 861C46800h
    add      rcx, rax
    mov      qword ptr [win_next_app_update_attempt], rcx
    call     refresh_app_update_controls
    mov      rcx, qword ptr [win_app_update_status]
    lea      rdx, [s_windows_could_not_start_the_update_operation_tr]
    call     set_text
    jmp      L_branch
L_do_ShellExecuteW:
    mov      rcx, qword ptr [win_window]
    mov      dword ptr [rsp + 40], 1
    mov      qword ptr [rsp + 32], 0
    lea      rdx, [s_open]
    lea      r8, [s_https_github_com_bommerts_media_center_updater]
    xor      r9d, r9d
    call     qword ptr [__imp_ShellExecuteW]
    cmp      rax, 32
    jg       L_branch
    mov      rax, qword ptr [rsp + 376]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    lea      rcx, [s_the_download_page_could_not_be_opened]
    lea      rdx, [s_open_https_github_com_bommerts_media_center_upd]
    add      rsp, 384
    pop      rbx
    pop      rdi
    pop      rsi
    jmp      show_notice
L_branch:
    mov      rax, qword ptr [rsp + 376]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 384
    pop      rbx
    pop      rdi
    pop      rsi
    ret
L_branch_2:
    mov      rcx, qword ptr [win_app_update_status]
    mov      rax, qword ptr [rsp + 376]
    xor      rax, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rax
    jne      L_cookie_error
    lea      rdx, [s_wait_for_the_current_check_or_installation_to_f]
    add      rsp, 384
    pop      rbx
    pop      rdi
    pop      rsi
    jmp      set_text
L_cookie_error:
    mov      rcx, qword ptr [rsp + 376]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
install_app_update ENDP

; save_preferences(bool save_connections, bool reviewed) -> bool
save_preferences PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 4192
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 4184], rax
    mov      al, 1
    cmp      byte ptr [win_initializing], 0
    jne      L_branch
    mov      ebx, edx
    mov      ebp, ecx
    mov      rsi, qword ptr [win_settings]
    lea      rdx, [win_schedule_timing]
    lea      rcx, [rsp + 64]
    call     read_timing
    mov      rcx, qword ptr [win_schedule_toggle]
    mov      r14, qword ptr [__imp_SendMessageW]
    mov      edx, 240
    xor      r8d, r8d
    xor      r9d, r9d
    call     r14
    mov      rdi, rax
    cmp      rax, 1
    sete     r12b
    mov      rcx, qword ptr [win_theme]
    mov      edx, 327
    xor      r8d, r8d
    xor      r9d, r9d
    call     r14
    mov      r15b, 1
    cmp      byte ptr [rsi + 38], r12b
    jne      L_do_str_copy
    mov      ecx, dword ptr [rsi + 40]
    cmp      ecx, dword ptr [rsp + 64]
    jne      L_do_str_copy
    mov      ecx, dword ptr [rsi + 44]
    cmp      ecx, dword ptr [rsp + 68]
    jne      L_do_str_copy
    mov      ecx, dword ptr [rsi + 52]
    cmp      ecx, dword ptr [rsp + 76]
    jne      L_do_str_copy
    mov      ecx, dword ptr [rsi + 56]
    cmp      ecx, dword ptr [rsp + 80]
    jne      L_do_str_copy
    mov      ecx, dword ptr [rsi + 60]
    cmp      ecx, dword ptr [rsp + 84]
    setne    r15b
L_do_str_copy:
    xor      ecx, ecx
    cmp      eax, 3
    cdqe
    cmovae   rax, rcx
    lea      rcx, [save_preferences_themes]
    mov      r8, qword ptr [rcx + 8*rax]
    lea      rcx, [rsi + 4]
    mov      edx, 16
    call     str_copy
    mov      byte ptr [rsi + 38], r12b
    movups   xmm0, xmmword ptr [rsp + 64]
    movups   xmmword ptr [rsi + 40], xmm0
    mov      rax, qword ptr [rsp + 80]
    mov      qword ptr [rsi + 56], rax
    mov      rcx, qword ptr [win_tray_toggle]
    mov      edx, 240
    xor      r8d, r8d
    xor      r9d, r9d
    call     r14
    cmp      rax, 1
    sete     byte ptr [rsi + 36]
    mov      rcx, qword ptr [win_start_minimized]
    mov      edx, 240
    xor      r8d, r8d
    xor      r9d, r9d
    call     r14
    cmp      rax, 1
    sete     byte ptr [rsi + 37]
    mov      rcx, qword ptr [win_app_update_check_toggle]
    mov      edx, 240
    xor      r8d, r8d
    xor      r9d, r9d
    call     r14
    cmp      rax, 1
    sete     byte ptr [rsi + 112]
    mov      rcx, qword ptr [win_app_update_install_toggle]
    mov      edx, 240
    xor      r8d, r8d
    xor      r9d, r9d
    call     r14
    cmp      rax, 1
    sete     byte ptr [rsi + 113]
    lea      rdx, [win_app_update_timing]
    lea      r14, [rsp + 2136]
    mov      rcx, r14
    call     read_timing
    mov      rax, qword ptr [r14 + 16]
    mov      qword ptr [rsi + 132], rax
    movups   xmm0, xmmword ptr [r14]
    movups   xmmword ptr [rsi + 116], xmm0
    test     bpl, bpl
    je       L_do_dto_now
    mov      rcx, qword ptr [win_settings]
    mov      edx, 2
    call     settings_program
    lea      rdx, [rax + 6]
    mov      rcx, qword ptr [win_radarr_url]
    mov      r8d, URL_CHARS
    mov      r9b, 1
    call     get_text
    mov      rcx, qword ptr [win_settings]
    mov      edx, 2
    call     settings_program
    mov      r14d, PROGRAM_KEY
    lea      rdx, [rax + r14]
    mov      rcx, qword ptr [win_radarr_key]
    mov      r8d, KEY_CHARS
    mov      r9b, 1
    call     get_text
    mov      rcx, qword ptr [win_settings]
    mov      edx, 3
    call     settings_program
    lea      rdx, [rax + 6]
    mov      rcx, qword ptr [win_sonarr_url]
    mov      r8d, URL_CHARS
    mov      r9b, 1
    call     get_text
    mov      rcx, qword ptr [win_settings]
    mov      edx, 3
    call     settings_program
    add      r14, rax
    mov      rcx, qword ptr [win_sonarr_key]
    mov      rdx, r14
    mov      r8d, KEY_CHARS
    mov      r9b, 1
    call     get_text
L_do_dto_now:
    test     r15b, r15b
    je       L_do_store_save_reviewed
    lea      r15, [rsi + 88]
    cmp      rdi, 1
    jne      L_next
    lea      rdi, [rsp + 40]
    mov      rcx, rdi
    call     dto_now
    lea      r14, [rsp + 2136]
    lea      rdx, [rsp + 64]
    mov      rcx, r14
    mov      r8, rdi
    call     coordinator_compute_next_run
    mov      rax, qword ptr [r14 + 16]
    mov      qword ptr [r15 + 16], rax
    movups   xmm0, xmmword ptr [r14]
    movups   xmmword ptr [r15], xmm0
    jmp      L_do_store_save_reviewed
L_next:
    mov      byte ptr [r15], 0
L_do_store_save_reviewed:
    mov      rcx, qword ptr [win_store]
    lea      r8, [rsp + 2136]
    mov      r9d, 1024
    mov      rdx, rsi
    test     bl, bl
    je       L_do_store_save
    call     store_save_reviewed
    jmp      L_do_set_text
L_do_store_save:
    call     store_save_if_changed
L_do_set_text:
    test     al, al
    je       L_do_str_fmt
    mov      rcx, qword ptr [win_settings_status]
    lea      rdx, [s_preferences_saved]
    call     set_text
    mov      al, 1
    jmp      L_branch
L_do_str_fmt:
    lea      r8, [s_could_not_save_preferences_s]
    lea      rsi, [rsp + 88]
    lea      rdi, [rsp + 2136]
    mov      edx, 1024
    mov      rcx, rsi
    mov      r9, rdi
    call     str_fmt
    mov      rcx, qword ptr [win_settings_status]
    mov      rdx, rsi
    call     set_text
    lea      rcx, [s_preferences_could_not_be_saved]
    mov      rdx, rdi
    mov      r8d, 3
    call     show_summary
    xor      eax, eax
L_branch:
    mov      rcx, qword ptr [rsp + 4184]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 4192
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 4184]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
save_preferences ENDP

; close_window(void)
close_window PROC PRIVATE FRAME
    frame_space 40
    .endprolog
    mov      byte ptr [win_exiting], 1
    lea      rcx, [win_tray]
    call     tray_remove
    mov      rcx, qword ptr [win_window]
    add      rsp, 40
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      qword ptr [__imp_DestroyWindow]
close_window ENDP

; request_exit(void)
request_exit PROC PRIVATE FRAME
    push_nv  rsi
    frame_space 80
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 72], rax
    mov      rcx, qword ptr [win_coordinator]
    call     coordinator_is_busy
    test     al, al
    je       L_do_save_preferences
    call     show_window
    mov      rax, qword ptr [rsp + 72]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    lea      rcx, [s_an_update_operation_is_running]
    lea      rdx, [s_wait_for_the_current_check_or_installation_to_f_2]
    add      rsp, 80
    pop      rsi
    jmp      show_notice
L_do_save_preferences:
    mov      rax, qword ptr [win_store]
    cmp      word ptr [rax + 2048], 0
    jne      L_do_tray_remove
    mov      cl, 1
    xor      edx, edx
    call     save_preferences
    test     al, al
    jne      L_do_tray_remove
    ; Bad connection details or a failed write must not leave the user unable to exit.
    call     show_window
    mov      byte ptr [win_dialog_open], 1
    lea      rsi, [rsp + 68]
    mov      dword ptr [rsi], 7
    mov      rcx, qword ptr [win_window]
    mov      qword ptr [rsp + 56], rsi
    lea      rax, [s_your_settings_could_not_be_saved_choose_no_to_r]
    mov      qword ptr [rsp + 32], rax
    mov      qword ptr [rsp + 48], 65535
    mov      dword ptr [rsp + 40], 6
    lea      r8, [s_media_center_updater]
    lea      r9, [s_exit_without_saving_changes]
    xor      edx, edx
    call     qword ptr [__imp_TaskDialog]
    mov      byte ptr [win_dialog_open], 0
    cmp      dword ptr [rsi], 6
    jne      L_branch
L_do_tray_remove:
    mov      byte ptr [win_exiting], 1
    lea      rcx, [win_tray]
    call     tray_remove
    mov      rcx, qword ptr [win_window]
    call     qword ptr [__imp_DestroyWindow]
L_branch:
    mov      rax, qword ptr [rsp + 72]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 80
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 72]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
request_exit ENDP

; show_interval(const TimingControls *controls)
show_interval PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 72
    .endprolog
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 64], rax
    mov      rax, qword ptr [rcx]
    mov      edi, dword ptr [rax + 4]
    mov      ecx, dword ptr [rax + 8]
    call     interval_unit_minutes
    mov      ecx, eax
    mov      eax, edi
    cdq
    idiv     ecx
    lea      r8, [s_d]
    lea      rdi, [rsp + 32]
    mov      edx, 16
    mov      rcx, rdi
    mov      r9d, eax
    call     str_fmt
    mov      rcx, qword ptr [rsi + 32]
    mov      rdx, rdi
    call     ui_set_text
    mov      rax, qword ptr [rsp + 64]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 72
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 64]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
show_interval ENDP

; change_interval(const TimingControls *controls, int delta)
change_interval PROC PRIVATE FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 80
    .endprolog
    mov      edi, edx
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 72], rax
    mov      rcx, qword ptr [rcx + 56]
    mov      edx, 327
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    mov      rbx, rax
    cmp      ebx, 3
    jb       L_do_interval_unit_minutes
    mov      rax, qword ptr [rsi]
    mov      ebx, dword ptr [rax + 8]
L_do_interval_unit_minutes:
    mov      ecx, ebx
    call     interval_unit_minutes
    mov      ebp, eax
    test     ebx, ebx
    lea      r14d, [rdi + 4*rdi]
    cmovne   r14d, edi
    mov      rcx, rsi
    call     read_interval
    cdq
    idiv     ebp
    add      r14d, eax
    mov      ecx, r14d
    mov      edx, ebx
    call     interval_from_unit
    cdq
    idiv     ebp
    lea      r8, [s_d]
    lea      rdi, [rsp + 40]
    mov      edx, 16
    mov      rcx, rdi
    mov      r9d, eax
    call     str_fmt
    mov      rcx, qword ptr [rsi + 32]
    mov      rdx, rdi
    call     qword ptr [__imp_SetWindowTextW]
    mov      rax, qword ptr [rsp + 72]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 80
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 72]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
change_interval ENDP

; selected_days(const TimingControls *controls) -> int
selected_days PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      rsi, rcx
    xor      r14d, r14d
    mov      r15, qword ptr [__imp_SendMessageW]
    xor      ebx, ebx
    xor      edi, edi
L_test_is_checked_controls_days:
    mov      rcx, qword ptr [rsi + 8*rbx + 96]
    mov      edx, 240
    xor      r8d, r8d
    xor      r9d, r9d
    call     r15
    mov      edx, 1
    mov      ecx, ebx
    shl      edx, cl
    cmp      rax, 1
    cmovne   edx, r14d
    or       edi, edx
    inc      rbx
    cmp      rbx, 7
    jne      L_test_is_checked_controls_days
    mov      eax, edi
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
selected_days ENDP

; read_interval(const TimingControls *controls) -> int
read_interval PROC PRIVATE FRAME
    ; The interval the boxes describe, in minutes and within the allowed range. A box that is empty or holds
    ; something other than a number (it can be pasted in) keeps the saved number.
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 80
    .endprolog
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 72], rax
    mov      rcx, qword ptr [rcx + 32]
    lea      rdi, [rsp + 40]
    mov      rdx, rdi
    mov      r8d, 16
    mov      r9b, 1
    call     get_text
    movzx    ecx, word ptr [rdi]
    xor      edi, edi
    test     cx, cx
    je       L_do_SendMessageW
    lea      rax, [rsp + 42]
L_test_p_l_0_p_l_9_count_100000:
    cmp      cx, 48
    jb       L_set_text_0
    cmp      cx, 57
    ja       L_set_text_0
    cmp      edi, 100001
    jge      L_set_text_0
    movzx    ecx, cx
    lea      edx, [rdi + 4*rdi]
    lea      edi, [rcx + 2*rdx]
    add      edi, -48
    movzx    ecx, word ptr [rax]
    add      rax, 2
    test     cx, cx
    jne      L_test_p_l_0_p_l_9_count_100000
    jmp      L_do_SendMessageW
L_set_text_0:
    mov      word ptr [rsp + 40], 0
L_do_SendMessageW:
    mov      rcx, qword ptr [rsi + 56]
    mov      edx, 327
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    mov      rbx, rax
    cmp      ebx, 3
    jb       L_do_interval_unit_minutes
    mov      rax, qword ptr [rsi]
    mov      ebx, dword ptr [rax + 8]
L_do_interval_unit_minutes:
    cmp      word ptr [rsp + 40], 0
    jne      L_do_interval_from_unit
    mov      rax, qword ptr [rsi]
    mov      esi, dword ptr [rax + 4]
    mov      ecx, dword ptr [rax + 8]
    call     interval_unit_minutes
    mov      ecx, eax
    mov      eax, esi
    cdq
    idiv     ecx
    mov      edi, eax
L_do_interval_from_unit:
    mov      ecx, edi
    mov      edx, ebx
    call     interval_from_unit
    mov      rcx, qword ptr [rsp + 72]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 80
    pop      rbx
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 72]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
read_interval ENDP

; start_run(bool install, bool scheduled)
start_run PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      ebx, edx
    mov      edi, ecx
    mov      ecx, 31888
    call     xalloc
    mov      rsi, rax
    test     dil, dil
    je       L_set_job_scheduled
    call     app_is_development
    xor      al, 1
    jmp      L_do_coordinator_begin
L_set_job_scheduled:
    xor      eax, eax
L_do_coordinator_begin:
    mov      byte ptr [rsi + SNAPSHOT_BYTES], al
    mov      byte ptr [rsi + 31885], bl
    mov      rcx, qword ptr [win_coordinator]
    mov      rdx, rsi
    call     coordinator_begin
    test     al, al
    je       L_branch
    ; The job owns a complete snapshot. Start I/O while the UI thread
    ; disables controls. Results are posted and handled after this command.
    lea      rcx, [run_thread]
    mov      r8d, 31888
    mov      rdx, rsi
    call     start_thread
    test     al, al
    je       L_do_set_busy
    mov      cl, 1
    call     set_busy
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    ret
L_branch:
    mov      rcx, rsi
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    jmp      xfree
L_do_set_busy:
    mov      rax, qword ptr [win_coordinator]
    xor      ecx, ecx
    xchg     dword ptr [rax + 88], ecx
    xor      ecx, ecx
    call     set_busy
    test     bl, bl
    je       L_branch_2
    mov      rcx, qword ptr [win_coordinator]
    mov      edx, 1
    call     coordinator_schedule_finished
L_branch_2:
    lea      rcx, [s_check_could_not_start]
    lea      rdx, [s_windows_could_not_start_the_update_check_try_ag]
    mov      r8d, 3
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    jmp      show_summary
start_run ENDP

; start_thread(LPTHREAD_START_ROUTINE routine, void *parameter, size_t size) -> bool
start_thread PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 48
    .endprolog
    mov      rbx, r8
    mov      rsi, rdx
    mov      r8, rcx
    mov      qword ptr [rsp + 40], 0
    mov      dword ptr [rsp + 32], 0
    xor      ecx, ecx
    xor      edx, edx
    mov      r9, rsi
    call     qword ptr [__imp_CreateThread]
    mov      rdi, rax
    test     rax, rax
    je       L_do_fill_bytes
    mov      rcx, rdi
    call     qword ptr [__imp_CloseHandle]
    jmp      L_return
L_do_fill_bytes:
    mov      rcx, rsi
    xor      edx, edx
    mov      r8, rbx
    call     fill_bytes
    ; Roll back ownership on failure. Some jobs contain saved connection keys.
    mov      rcx, rsi
    call     xfree
L_return:
    test     rdi, rdi
    setne    al
    add      rsp, 48
    pop      rbx
    pop      rdi
    pop      rsi
    ret
start_thread ENDP

; run_thread(LPVOID parameter) -> DWORD WINAPI
run_thread PROC PRIVATE FRAME
    push_nv  rsi
    frame_space 32
    .endprolog
    mov      rsi, rcx
    mov      r8b, byte ptr [rcx + SNAPSHOT_BYTES]
    mov      rcx, qword ptr [win_coordinator]
    mov      rdx, rsi
    call     coordinator_execute
    movzx    r9d, byte ptr [rsi + 31885]
    movsxd   r8, eax
    mov      rcx, qword ptr [win_window]
    mov      edx, WM_APP_RUN_DONE
    call     qword ptr [__imp_PostMessageW]
    mov      r8d, 31888
    mov      rcx, rsi
    xor      edx, edx
    call     fill_bytes
    mov      rcx, rsi
    call     xfree
    xor      eax, eax
    add      rsp, 32
    pop      rsi
    ret
run_thread ENDP

; layout_children(Panel *panel, int width, int tab)
; Move siblings as one operation. Keep the batch local to this layout, including
; during nested messages. A failed DeferWindowPos discards all previous moves,
; so on any failure run the same layout once with ordinary SetWindowPos.
layout_children PROC PRIVATE FRAME
    push_nv  rbx
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    frame_space 72
    .endprolog
    mov      rbx, rcx
    mov      esi, edx
    mov      edi, r8d
    mov      rbp, qword ptr [win_batch]
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 56], rax
    mov      qword ptr [rsp + 32], rbx     ; owner panel
    mov      qword ptr [rsp + 40], 0       ; HDWP allocated on first move
    mov      qword ptr [rsp + 48], 0       ; shared client origin
    mov      rcx, qword ptr [rbx]
    lea      rdx, [rsp + 48]
    call     qword ptr [__imp_ClientToScreen]
    lea      rax, [rsp + 32]
    mov      qword ptr [win_batch], rax
layout_pass:
    mov      dword ptr [rbx + 10264], 0
    mov      rcx, rbx
    mov      edx, esi
    test     edi, edi
    je       updates_pass
    call     layout_settings
    jmp      finish_pass
updates_pass:
    call     layout_updates
finish_pass:
    cmp      qword ptr [win_batch], 0
    je       layout_done
    mov      qword ptr [win_batch], 0
    mov      rcx, qword ptr [rsp + 40]
    test     rcx, rcx
    je       layout_done
    cmp      rcx, -1
    je       layout_pass
    call     qword ptr [__imp_EndDeferWindowPos]
    test     eax, eax
    je       layout_pass
layout_done:
    mov      qword ptr [win_batch], rbp
    mov      rcx, qword ptr [rsp + 56]
    xor      rcx, rsp
    call     check_stack_cookie
    add      rsp, 72
    pop      rbp
    pop      rdi
    pop      rsi
    pop      rbx
    ret
layout_children ENDP

; layout_panel(int index)
layout_panel PROC PRIVATE FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 64
    .endprolog
    mov      edi, ecx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 56], rax
    movsxd   rax, ecx
    imul     rbx, rax, 10272
    lea      r14, [win_instance]
    mov      rcx, qword ptr [rbx + r14 + 6752]
    lea      rsi, [rsp + 40]
    mov      rdx, rsi
    call     qword ptr [__imp_GetClientRect]
    cmp      dword ptr [rsi + 8], 0
    jle      L_branch
    lea      rsi, [rbx + r14]
    add      rsi, 6752
    mov      byte ptr [rsi + 16], 0
    mov      ebx, dword ptr [rsi + 8]
    mov      r14b, 1
    xor      ebp, ebp
L_place_children:
    mov      rcx, rsi
    mov      edx, dword ptr [rsp + 48]
    mov      r8d, edi
    call     layout_children
    mov      eax, dword ptr [rsi + 8]
    mov      ecx, dword ptr [rsi + 12]
    sub      ecx, dword ptr [rsp + 52]
    test     ecx, ecx
    cmovle   ecx, ebp
    cmp      eax, ecx
    jle      compare_decor
    mov      dword ptr [rsi + 8], ecx
    mov      eax, ecx
    test     r14b, 1
    mov      r14d, 0
    jne      L_place_children
compare_decor:
    movsxd   rdi, dword ptr [rsi + 10264]
    ; The cards are drawn at their place minus the scroll position, so a changed position moves them too.
    cmp      eax, ebx
    jne      L_do_copy_bytes
    cmp      edi, dword ptr [rsi + 10268]
    jne      L_do_copy_bytes
    ; A change to one status dot need not repaint every card. Invalidate both
    ; the previous and current bounds, including one pixel for antialiasing.
    test     edi, edi
    je       L_do_update_scroll_bar
    lea      rbp, [rsi + 24]
    lea      rbx, [rsi + 5144]
next_decor:
    movdqu   xmm0, xmmword ptr [rbp]
    movdqu   xmm1, xmmword ptr [rbp + 16]
    movdqu   xmm2, xmmword ptr [rbx]
    movdqu   xmm3, xmmword ptr [rbx + 16]
    pcmpeqb  xmm2, xmm0
    pcmpeqb  xmm3, xmm1
    pand     xmm2, xmm3
    pmovmskb eax, xmm2
    cmp      eax, 0ffffh
    je       unchanged_decor
    lea      rcx, [rsp + 32]
    lea      rdx, [rbp + 4]
    lea      r8, [rbx + 4]
    call     qword ptr [__imp_UnionRect]
    mov      eax, dword ptr [rsi + 8]
    sub      dword ptr [rsp + 36], eax
    sub      dword ptr [rsp + 44], eax
    dec      dword ptr [rsp + 32]
    dec      dword ptr [rsp + 36]
    inc      dword ptr [rsp + 40]
    inc      dword ptr [rsp + 44]
    movdqu   xmm0, xmmword ptr [rbp]
    movdqu   xmm1, xmmword ptr [rbp + 16]
    movdqu   xmmword ptr [rbx], xmm0
    movdqu   xmmword ptr [rbx + 16], xmm1
    mov      rcx, qword ptr [rsi]
    lea      rdx, [rsp + 32]
    mov      r8d, 1
    call     qword ptr [__imp_InvalidateRect]
unchanged_decor:
    add      rbp, 32
    add      rbx, 32
    dec      edi
    jne      next_decor
    jmp      L_do_update_scroll_bar
L_do_copy_bytes:
    lea      rcx, [rsi + 5144]
    lea      rdx, [rsi + 24]
    shl      rdi, 5
    mov      r8, rdi
    call     copy_bytes
    mov      eax, dword ptr [rsi + 10264]
    mov      dword ptr [rsi + 10268], eax
    mov      rcx, qword ptr [rsi]
    xor      edx, edx
    mov      r8d, 1
    call     qword ptr [__imp_InvalidateRect]
L_do_update_scroll_bar:
    mov      rcx, rsi
    call     update_scroll_bar
L_branch:
    mov      rax, qword ptr [rsp + 56]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 64
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 56]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
layout_panel ENDP

; layout_updates(Panel *panel, int width)
layout_updates PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 120
    .endprolog
    mov      r14d, edx
    mov      rbp, rcx
    mov      ecx, 32
    call     ui_px
    mov      ebx, eax
    mov      ecx, 700
    call     ui_px
    sub      r14d, ebx
    sub      r14d, ebx
    cmp      r14d, eax
    cmovle   r14d, eax
    mov      ecx, 8
    call     ui_px
    mov      esi, eax
    mov      ecx, 5
    call     ui_line_height
    mov      r13d, eax
    mov      ecx, 32
    call     ui_px
    mov      dword ptr [rsp + 72], eax
    mov      dword ptr [rsp + 32], r14d
    lea      rdx, [win_summary]
    mov      rcx, rbp
    mov      r8d, ebx
    mov      r9d, esi
    call     layout_info
    mov      edi, eax
    mov      ecx, 18
    call     ui_px
    mov      r12d, eax
    add      r12d, esi
    add      r12d, edi
    mov      rcx, qword ptr [win_monitored_text]
    call     ui_text_size
    mov      rsi, rax
    mov      edi, esi
    shr      rsi, 32
    mov      ecx, 20
    call     ui_px
    add      eax, edi
    mov      ecx, r14d
    sub      ecx, eax
    mov      rdx, qword ptr [win_apps_title]
    mov      dword ptr [rsp + 40], r13d
    mov      dword ptr [rsp + 32], ecx
    mov      rcx, rbp
    mov      r8d, ebx
    mov      r9d, r12d
    call     place
    mov      eax, r13d
    sub      eax, esi
    mov      r9d, eax
    shr      r9d, 31
    add      r9d, eax
    sar      r9d, 1
    add      r9d, r12d
    lea      r15d, [r14 + rbx]
    mov      r8d, r15d
    sub      r8d, edi
    mov      rdx, qword ptr [win_monitored_text]
    mov      dword ptr [rsp + 40], esi
    mov      dword ptr [rsp + 32], edi
    mov      rcx, rbp
    call     place
    mov      ecx, 16
    call     ui_px
    mov      esi, eax
    mov      dword ptr [rsp + 64], r13d
    add      esi, r13d
    add      esi, r12d
    xor      r12d, r12d
    lea      r13, [win_instance]
L_do_layout_program:
    lea      rdx, [r12 + r13]
    add      rdx, 27368
    mov      dword ptr [rsp + 32], r14d
    mov      rcx, rbp
    mov      r8d, ebx
    mov      r9d, esi
    call     layout_program
    mov      edi, eax
    mov      ecx, 10
    call     ui_px
    add      esi, eax
    add      esi, edi
    add      r12, 2536
    cmp      r12, 12680
    jne      L_do_layout_program
    mov      ecx, 8
    call     ui_px
    mov      r12d, eax
    add      r12d, esi
    mov      rcx, qword ptr [win_open_logs]
    call     ui_text_size
    mov      rdi, rax
    mov      ecx, 24
    call     ui_px
    mov      esi, eax
    add      esi, edi
    mov      ecx, 20
    call     ui_px
    add      eax, esi
    mov      ecx, r14d
    sub      ecx, eax
    mov      edi, dword ptr [rsp + 72]
    mov      eax, edi
    mov      r8d, dword ptr [rsp + 64]
    sub      eax, r8d
    mov      r9d, eax
    shr      r9d, 31
    add      r9d, eax
    sar      r9d, 1
    add      r9d, r12d
    mov      rdx, qword ptr [win_activity_title]
    mov      dword ptr [rsp + 40], r8d
    mov      dword ptr [rsp + 32], ecx
    mov      rcx, rbp
    mov      r8d, ebx
    call     place
    sub      r15d, esi
    mov      rdx, qword ptr [win_open_logs]
    mov      dword ptr [rsp + 40], edi
    mov      dword ptr [rsp + 32], esi
    mov      rcx, rbp
    mov      r8d, r15d
    mov      r9d, r12d
    call     place
    mov      ecx, 16
    call     ui_px
    mov      esi, eax
    add      esi, edi
    add      esi, r12d
    xor      eax, eax
    mov      dword ptr [rsp + 48], eax
    mov      dword ptr [rsp + 40], eax
    mov      dword ptr [rsp + 32], r14d
    mov      qword ptr [rsp + 56], 0
    mov      rcx, rbp
    xor      edx, edx
    mov      r8d, ebx
    mov      r9d, esi
    call     add_decor
    mov      dword ptr [rsp + 80], eax
    mov      ecx, 16
    call     ui_px
    mov      r15d, eax
    add      r15d, ebx
    mov      ecx, 32
    call     ui_px
    sub      r14d, eax
    mov      ecx, 16
    call     ui_px
    mov      ebx, eax
    add      ebx, esi
    mov      eax, dword ptr [win_activity_count]
    test     eax, eax
    mov      rdi, r14
    jne      L_branch
    mov      rdx, qword ptr [win_empty_activity]
    mov      dword ptr [rsp + 32], edi
    mov      rcx, rbp
    mov      r8d, r15d
    mov      r9d, ebx
    call     place_text
    add      ebx, eax
    mov      eax, dword ptr [win_activity_count]
L_branch:
    test     eax, eax
    mov      qword ptr [rsp + 96], rbp
    jle      L_next
    lea      r13, [win_activity_rows+16]
    xor      ecx, ecx
    mov      dword ptr [rsp + 84], r15d
    mov      qword ptr [rsp + 104], rdi
L_do_ui_px:
    mov      qword ptr [rsp + 72], rcx
    mov      ecx, 120
    call     ui_px
    mov      r15d, eax
    mov      ecx, 140
    call     ui_px
    mov      r12d, eax
    mov      ecx, 16
    call     ui_px
    mov      r14d, eax
    lea      eax, [r15 + r12]
    mov      qword ptr [rsp + 112], r12
    mov      ecx, r14d
    mov      qword ptr [rsp + 64], rcx
    lea      eax, [rax + 2*rcx]
    sub      edi, eax
    mov      dword ptr [rsp + 92], edi
    mov      rcx, qword ptr [r13 - 16]
    mov      edx, r15d
    call     ui_text_height
    mov      esi, eax
    mov      dword ptr [rsp + 88], eax
    mov      rcx, qword ptr [r13 - 8]
    mov      edx, r12d
    call     ui_text_height
    mov      ebp, eax
    mov      rcx, qword ptr [r13]
    mov      edx, edi
    call     ui_text_height
    mov      edi, eax
    mov      ecx, 5
    call     ui_px
    add      ebx, eax
    mov      rdx, qword ptr [r13 - 16]
    mov      dword ptr [rsp + 40], esi
    mov      dword ptr [rsp + 32], r15d
    mov      rsi, qword ptr [rsp + 96]
    mov      rcx, rsi
    mov      r12d, dword ptr [rsp + 84]
    mov      r8d, r12d
    mov      r9d, ebx
    call     place
    add      r15d, r12d
    add      r14d, r15d
    mov      rdx, qword ptr [r13 - 8]
    mov      dword ptr [rsp + 40], ebp
    mov      r12, qword ptr [rsp + 112]
    mov      dword ptr [rsp + 32], r12d
    mov      rcx, rsi
    mov      r8d, r14d
    mov      r9d, ebx
    call     place
    mov      rax, qword ptr [rsp + 64]
    lea      r8d, [r12 + 2*rax]
    add      r8d, r15d
    mov      rdx, qword ptr [r13]
    mov      dword ptr [rsp + 40], edi
    mov      eax, dword ptr [rsp + 92]
    mov      dword ptr [rsp + 32], eax
    mov      rcx, rsi
    mov      r9d, ebx
    call     place
    cmp      ebp, edi
    cmovg    edi, ebp
    mov      eax, dword ptr [rsp + 88]
    cmp      eax, edi
    cmovg    edi, eax
    mov      ecx, 5
    call     ui_px
    mov      rcx, qword ptr [rsp + 72]
    mov      esi, eax
    add      esi, ebx
    add      esi, edi
    mov      rdi, qword ptr [rsp + 104]
    inc      rcx
    movsxd   rax, dword ptr [win_activity_count]
    add      r13, 24
    mov      ebx, esi
    cmp      rcx, rax
    jl       L_do_ui_px
    jmp      L_do_ui_px_2
L_next:
    mov      esi, ebx
L_do_ui_px_2:
    mov      ecx, 16
    call     ui_px
    mov      edi, eax
    add      edi, esi
    movsxd   rax, dword ptr [rsp + 80]
    shl      rax, 5
    mov      rsi, qword ptr [rsp + 96]
    mov      dword ptr [rsi + rax + 40], edi
    mov      ecx, 24
    call     ui_px
    add      eax, edi
    mov      dword ptr [rsi + 12], eax
    add      rsp, 120
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
layout_updates ENDP

; layout_settings(Panel *panel, int width)
layout_settings PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 280
    .endprolog
    mov      edi, edx
    mov      r15, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 272], rax
    mov      ecx, 32
    call     ui_px
    mov      ebx, eax
    mov      ecx, 700
    call     ui_px
    mov      ebp, edi
    sub      ebp, ebx
    sub      ebp, ebx
    cmp      ebp, eax
    cmovle   ebp, eax
    mov      ecx, 1000
    call     ui_px
    cmp      ebp, eax
    jle      L_do_ui_px
    mov      ecx, 1000
    call     ui_px
    mov      ebp, eax
L_do_ui_px:
    sub      edi, ebp
    mov      eax, edi
    shr      eax, 31
    add      eax, edi
    sar      eax, 1
    cmp      eax, ebx
    cmovle   eax, ebx
    mov      rdi, rax
    mov      ecx, 8
    call     ui_px
    mov      ebx, eax
    mov      ecx, 22
    call     ui_px
    mov      qword ptr [rsp + 128], rax
    lea      ecx, [rdi + rax]
    mov      qword ptr [rsp + 64], rcx
    mov      r13d, ebp
    sub      r13d, eax
    sub      r13d, eax
    mov      ecx, 32
    call     ui_px
    mov      dword ptr [rsp + 76], eax
    xor      r12d, r12d
    xor      ecx, ecx
    call     ui_line_height
    mov      qword ptr [rsp + 160], rax
    mov      ecx, 96
    call     ui_px
    mov      dword ptr [rsp + 72], eax
    mov      ecx, 24
    call     ui_px
    mov      qword ptr [rsp + 144], rax
    mov      ecx, 24
    call     ui_px
    mov      r14d, eax
    mov      rdx, qword ptr [win_settings_title]
    mov      dword ptr [rsp + 32], ebp
    mov      rcx, r15
    mov      rsi, rdi
    mov      r8d, esi
    mov      r9d, ebx
    call     place_text
    mov      edi, eax
    mov      ecx, 12
    call     ui_px
    add      ebx, eax
    add      ebx, edi
    mov      rdx, qword ptr [win_settings_intro]
    mov      dword ptr [rsp + 32], ebp
    mov      dword ptr [rsp + 92], ebp
    mov      rcx, r15
    mov      r8d, esi
    mov      qword ptr [rsp + 112], rsi
    mov      r9d, ebx
    call     place_text
    mov      edi, eax
    mov      ecx, 18
    call     ui_px
    add      ebx, eax
    add      ebx, edi
    ; Scheduled updates.
    mov      qword ptr [rsp + 56], r12
    mov      dword ptr [rsp + 48], r12d
    mov      dword ptr [rsp + 40], r12d
    mov      dword ptr [rsp + 32], ebp
    mov      rcx, r15
    xor      edx, edx
    mov      r8d, esi
    mov      r9d, ebx
    call     add_decor
    mov      dword ptr [rsp + 136], eax
    add      ebx, dword ptr [rsp + 128]
    mov      ecx, 130
    call     ui_px
    mov      ecx, r13d
    sub      ecx, eax
    mov      rdx, qword ptr [win_schedule_title]
    mov      dword ptr [rsp + 32], ecx
    mov      rcx, r15
    mov      r8, qword ptr [rsp + 64]
    mov      r9d, ebx
    call     place_text
    mov      ebp, eax
    mov      ecx, 5
    call     ui_px
    mov      edi, eax
    mov      ecx, 130
    call     ui_px
    mov      esi, r13d
    sub      esi, eax
    mov      ecx, 5
    call     ui_px
    lea      r9d, [rax + rbx]
    add      r9d, ebp
    mov      rdx, qword ptr [win_schedule_description]
    mov      dword ptr [rsp + 32], esi
    mov      rcx, r15
    mov      rsi, qword ptr [rsp + 64]
    mov      r8d, esi
    call     place_text
    add      edi, ebp
    add      edi, eax
    mov      eax, edi
    mov      rcx, qword ptr [rsp + 144]
    sub      eax, ecx
    mov      r9d, eax
    shr      r9d, 31
    add      r9d, eax
    sar      r9d, 1
    add      r9d, ebx
    lea      r8d, [rsi + r13]
    mov      dword ptr [rsp + 96], r8d
    mov      eax, dword ptr [rsp + 72]
    sub      r8d, eax
    mov      rdx, qword ptr [win_schedule_toggle]
    mov      dword ptr [rsp + 40], ecx
    mov      dword ptr [rsp + 32], eax
    mov      rcx, r15
    call     place
    mov      ecx, 16
    call     ui_px
    add      ebx, eax
    add      ebx, edi
    mov      dword ptr [rsp + 32], r13d
    lea      rdx, [win_schedule_timing]
    mov      rcx, r15
    mov      r8d, esi
    mov      r9d, ebx
    call     layout_timing
    mov      dword ptr [rsp + 80], eax
    mov      rcx, qword ptr [win_schedule_check_now]
    call     ui_text_size
    mov      rsi, rax
    mov      ecx, 24
    call     ui_px
    mov      ebx, eax
    add      ebx, esi
    mov      dword ptr [rsp + 124], ebx
    mov      edi, dword ptr [rsp + 76]
    mov      ecx, 12
    call     ui_px
    add      eax, ebx
    mov      ebp, r13d
    sub      ebp, eax
    mov      rcx, qword ptr [win_schedule_detail]
    mov      edx, ebp
    call     ui_text_height
    cmp      eax, edi
    mov      esi, edi
    cmovg    esi, eax
    mov      ecx, esi
    sub      ecx, eax
    mov      r9d, ecx
    shr      r9d, 31
    add      r9d, ecx
    sar      r9d, 1
    mov      ebx, dword ptr [rsp + 80]
    add      r9d, ebx
    mov      rdx, qword ptr [win_schedule_detail]
    mov      dword ptr [rsp + 40], eax
    mov      dword ptr [rsp + 32], ebp
    mov      rcx, r15
    mov      rbp, qword ptr [rsp + 64]
    mov      r8d, ebp
    call     place
    mov      eax, esi
    sub      eax, edi
    mov      r9d, eax
    shr      r9d, 31
    add      r9d, eax
    sar      r9d, 1
    add      r9d, ebx
    mov      r8d, dword ptr [rsp + 96]
    mov      eax, dword ptr [rsp + 124]
    sub      r8d, eax
    mov      rdx, qword ptr [win_schedule_check_now]
    mov      dword ptr [rsp + 40], edi
    mov      dword ptr [rsp + 32], eax
    mov      rcx, r15
    call     place
    mov      ecx, 16
    call     ui_px
    mov      ebx, eax
    add      ebx, esi
    add      ebx, dword ptr [rsp + 80]
    mov      rdx, qword ptr [win_schedule_note]
    mov      dword ptr [rsp + 32], r13d
    mov      rcx, r15
    mov      r8d, ebp
    mov      r9d, ebx
    call     place_text
    mov      rsi, qword ptr [rsp + 128]
    add      ebx, esi
    add      ebx, eax
    lea      rax, [r15 + 24]
    mov      qword ptr [rsp + 152], rax
    movsxd   rax, dword ptr [rsp + 136]
    shl      rax, 5
    mov      dword ptr [r15 + rax + 40], ebx
    mov      ecx, 18
    call     ui_px
    mov      edi, eax
    add      edi, ebx
    ; Wait while apps are in use.
    mov      qword ptr [rsp + 56], r12
    mov      dword ptr [rsp + 48], r12d
    mov      dword ptr [rsp + 40], r12d
    mov      eax, dword ptr [rsp + 92]
    mov      dword ptr [rsp + 32], eax
    mov      rcx, r15
    xor      edx, edx
    mov      r8, qword ptr [rsp + 112]
    mov      r9d, edi
    call     add_decor
    mov      dword ptr [rsp + 80], eax
    mov      rax, rsi
    add      edi, eax
    mov      rdx, qword ptr [win_usage_title]
    mov      dword ptr [rsp + 32], r13d
    mov      rcx, r15
    mov      rsi, rbp
    mov      r8d, ebp
    mov      r9d, edi
    call     place_text
    mov      ebx, eax
    mov      ecx, 5
    call     ui_px
    mov      ebp, eax
    add      ebp, edi
    add      ebp, ebx
    mov      rdx, qword ptr [win_usage_description]
    mov      dword ptr [rsp + 32], r13d
    mov      rcx, r15
    mov      r8d, esi
    mov      r9d, ebp
    call     place_text
    mov      edi, eax
    mov      ecx, 16
    call     ui_px
    mov      ebx, eax
    add      ebx, ebp
    mov      rbp, rsi
    add      ebx, edi
    lea      rsi, [win_instance]
L_do_place:
    mov      rdx, qword ptr [r12 + rsi + 29888]
    mov      dword ptr [rsp + 40], r14d
    mov      dword ptr [rsp + 32], r13d
    mov      rcx, r15
    mov      r8d, ebp
    mov      r9d, ebx
    call     place
    mov      ecx, 2
    call     ui_px
    add      ebx, r14d
    add      ebx, eax
    mov      ecx, 28
    call     ui_px
    mov      edi, r13d
    sub      edi, eax
    mov      ecx, 28
    call     ui_px
    lea      r8d, [rax + rbp]
    mov      rdx, qword ptr [r12 + rsi + 29896]
    mov      dword ptr [rsp + 32], edi
    mov      rcx, r15
    mov      r9d, ebx
    call     place_text
    mov      edi, eax
    mov      ecx, 8
    call     ui_px
    add      ebx, eax
    add      ebx, edi
    add      r12, 2536
    cmp      r12, 12680
    jne      L_do_place
    mov      qword ptr [rsp + 104], r13
    mov      rcx, qword ptr [win_pulsarr_key]
    mov      edx, -16
    call     qword ptr [__imp_GetWindowLongW]
    bt       eax, 28
    jb       L_do_ui_px_2
    mov      ecx, 8
    call     ui_px
    sub      ebx, eax
    jmp      L_do_ui_px_3
L_do_ui_px_2:
    mov      ecx, 560
    call     ui_px
    mov      rcx, qword ptr [rsp + 104]
    mov      esi, ecx
    cmp      ecx, eax
    mov      r12d, dword ptr [rsp + 96]
    jl       L_do_ui_text_size
    mov      ecx, 560
    call     ui_px
    mov      esi, eax
    mov      r12d, eax
    add      r12d, ebp
L_do_ui_text_size:
    mov      rcx, qword ptr [win_find_pulsarr_key]
    call     ui_text_size
    mov      r13, rax
    mov      ecx, 24
    call     ui_px
    add      eax, r13d
    mov      qword ptr [rsp + 96], rax
    mov      rcx, qword ptr [win_pulsarr_key_show]
    call     ui_text_size
    mov      rbp, rax
    mov      ecx, 24
    call     ui_px
    mov      r13d, eax
    add      r13d, ebp
    mov      ecx, 8
    call     ui_px
    mov      ebp, eax
    add      ebp, ebx
    mov      rdx, qword ptr [win_pulsarr_key_title]
    mov      dword ptr [rsp + 32], esi
    mov      rcx, r15
    mov      r8, qword ptr [rsp + 64]
    mov      r9d, ebp
    call     place_text
    mov      ebx, eax
    mov      ecx, 6
    call     ui_px
    mov      edi, eax
    add      edi, ebp
    add      edi, ebx
    mov      rdx, qword ptr [win_pulsarr_key_description]
    mov      dword ptr [rsp + 32], esi
    mov      rcx, r15
    mov      r8, qword ptr [rsp + 64]
    mov      r9d, edi
    call     place_text
    mov      ebp, eax
    mov      ecx, 6
    call     ui_px
    mov      ebx, eax
    add      ebx, edi
    add      ebx, ebp
    mov      rbp, qword ptr [rsp + 64]
    mov      ecx, 16
    call     ui_px
    mov      rdi, qword ptr [rsp + 96]
    add      eax, edi
    add      eax, r13d
    mov      ecx, esi
    sub      ecx, eax
    mov      rdx, qword ptr [win_pulsarr_key]
    mov      dword ptr [rsp + 32], ecx
    mov      rcx, r15
    mov      r8d, ebp
    mov      r9d, ebx
    call     place_field
    sub      r12d, edi
    mov      ecx, 8
    call     ui_px
    add      eax, r13d
    mov      r8d, r12d
    sub      r8d, eax
    mov      rdx, qword ptr [win_pulsarr_key_show]
    mov      eax, dword ptr [rsp + 76]
    mov      dword ptr [rsp + 40], eax
    mov      dword ptr [rsp + 32], r13d
    mov      r13d, esi
    mov      esi, eax
    mov      rcx, r15
    mov      r9d, ebx
    call     place
    mov      rdx, qword ptr [win_find_pulsarr_key]
    mov      dword ptr [rsp + 40], esi
    mov      dword ptr [rsp + 32], edi
    mov      rcx, r15
    mov      r8d, r12d
    mov      r9d, ebx
    call     place
    add      ebx, esi
    mov      ecx, 6
    call     ui_px
    lea      r9d, [rax + rbx]
    mov      rdx, qword ptr [win_pulsarr_key_status]
    mov      dword ptr [rsp + 32], r13d
    mov      rcx, r15
    mov      r8d, ebp
    call     place_text
    test     eax, eax
    je       L_do_ui_px_3
    mov      edi, eax
    mov      ecx, 6
    call     ui_px
    add      edi, ebx
    add      edi, eax
    mov      ebx, edi
L_do_ui_px_3:
    mov      r12, qword ptr [rsp + 128]
    add      ebx, r12d
    movsxd   rax, dword ptr [rsp + 80]
    shl      rax, 5
    lea      rcx, [r15 + 24]
    mov      dword ptr [rcx + rax + 16], ebx
    mov      ecx, 18
    call     ui_px
    add      ebx, eax
    xor      eax, eax
    ; Appearance and background behavior.
    mov      qword ptr [rsp + 56], rax
    mov      dword ptr [rsp + 48], eax
    mov      dword ptr [rsp + 40], eax
    mov      eax, dword ptr [rsp + 92]
    mov      dword ptr [rsp + 32], eax
    mov      rcx, r15
    xor      edx, edx
    mov      r8, qword ptr [rsp + 112]
    mov      r9d, ebx
    call     add_decor
    mov      dword ptr [rsp + 96], eax
    add      ebx, r12d
    mov      rdx, qword ptr [win_appearance_title]
    mov      rax, qword ptr [rsp + 104]
    mov      dword ptr [rsp + 32], eax
    mov      rsi, rax
    mov      rcx, r15
    mov      r8d, ebp
    mov      r9d, ebx
    call     place_text
    mov      edi, eax
    mov      ecx, 16
    call     ui_px
    add      ebx, eax
    add      ebx, edi
    mov      ecx, 230
    call     ui_px
    lea      edi, [rax + rbp]
    mov      ecx, 36
    call     ui_px
    add      edi, eax
    mov      ecx, 230
    call     ui_px
    mov      ebp, eax
    mov      ecx, 36
    call     ui_px
    add      eax, ebp
    sub      esi, eax
    mov      ecx, 210
    call     ui_px
    mov      rdx, qword ptr [win_theme_label]
    mov      r13, qword ptr [rsp + 160]
    mov      dword ptr [rsp + 40], r13d
    mov      dword ptr [rsp + 32], eax
    mov      rcx, r15
    mov      r8, qword ptr [rsp + 64]
    mov      r9d, ebx
    call     place
    mov      ecx, 210
    call     ui_px
    mov      ebp, eax
    mov      qword ptr [rsp + 80], r15
    lea      r15d, [rbx + r13]
    mov      ecx, 6
    call     ui_px
    lea      r9d, [rax + r15]
    mov      rdx, qword ptr [win_theme]
    mov      dword ptr [rsp + 32], ebp
    mov      rcx, qword ptr [rsp + 80]
    mov      r8, qword ptr [rsp + 64]
    call     place_combo
    mov      rdx, qword ptr [win_tray_label]
    mov      dword ptr [rsp + 40], r13d
    mov      dword ptr [rsp + 32], esi
    mov      rcx, qword ptr [rsp + 80]
    mov      r8d, edi
    mov      r9d, ebx
    call     place
    mov      ecx, 6
    call     ui_px
    mov      ebx, eax
    add      ebx, r15d
    mov      rdx, qword ptr [win_tray_toggle]
    mov      r13, qword ptr [rsp + 144]
    mov      dword ptr [rsp + 40], r13d
    mov      eax, dword ptr [rsp + 72]
    mov      dword ptr [rsp + 32], eax
    mov      rcx, qword ptr [rsp + 80]
    mov      r8d, edi
    mov      r9d, ebx
    call     place
    mov      ecx, 8
    call     ui_px
    mov      ebp, eax
    add      ebp, r13d
    add      ebp, ebx
    mov      rdx, qword ptr [win_tray_note]
    mov      dword ptr [rsp + 32], esi
    mov      rcx, qword ptr [rsp + 80]
    mov      r8d, edi
    mov      r9d, ebp
    call     place_text
    mov      ebx, eax
    mov      ecx, 8
    call     ui_px
    mov      r13d, eax
    add      r13d, ebp
    add      r13d, ebx
    mov      rdx, qword ptr [win_start_minimized]
    mov      dword ptr [rsp + 40], r14d
    mov      dword ptr [rsp + 32], esi
    mov      rcx, qword ptr [rsp + 80]
    mov      r8d, edi
    mov      r9d, r13d
    call     place
    mov      ecx, 8
    call     ui_px
    mov      ebx, eax
    add      ebx, r14d
    add      ebx, r13d
    mov      rdx, qword ptr [win_startup]
    mov      dword ptr [rsp + 40], r14d
    mov      dword ptr [rsp + 32], esi
    mov      rcx, qword ptr [rsp + 80]
    mov      r8d, edi
    mov      r9d, ebx
    call     place
    add      ebx, r14d
    mov      ecx, 6
    call     ui_px
    mov      edi, eax
    mov      ecx, 32
    call     ui_px
    mov      ebp, eax
    add      ebp, edi
    add      ebp, r15d
    mov      r15, qword ptr [rsp + 80]
    cmp      ebx, ebp
    cmovg    ebp, ebx
    add      ebp, r12d
    movsxd   rax, dword ptr [rsp + 96]
    shl      rax, 5
    mov      rcx, qword ptr [rsp + 152]
    mov      dword ptr [rcx + rax + 16], ebp
    mov      ecx, 18
    call     ui_px
    mov      edi, eax
    add      edi, ebp
    xor      eax, eax
    ; Auto-update.
    mov      qword ptr [rsp + 56], rax
    mov      dword ptr [rsp + 48], eax
    mov      dword ptr [rsp + 40], eax
    mov      eax, dword ptr [rsp + 92]
    mov      dword ptr [rsp + 32], eax
    mov      rcx, r15
    xor      edx, edx
    mov      r8, qword ptr [rsp + 112]
    mov      r9d, edi
    call     add_decor
    mov      dword ptr [rsp + 96], eax
    add      edi, r12d
    mov      rdx, qword ptr [win_app_update_title]
    mov      rsi, qword ptr [rsp + 104]
    mov      dword ptr [rsp + 32], esi
    mov      rcx, r15
    mov      r8, qword ptr [rsp + 64]
    mov      r9d, edi
    call     place_text
    mov      ebx, eax
    mov      ecx, 5
    call     ui_px
    mov      ebp, eax
    add      ebp, edi
    add      ebp, ebx
    mov      rdx, qword ptr [win_app_update_description]
    mov      dword ptr [rsp + 32], esi
    mov      rcx, r15
    mov      r8, qword ptr [rsp + 64]
    mov      r9d, ebp
    call     place_text
    mov      edi, eax
    mov      ecx, 16
    call     ui_px
    mov      ebx, eax
    add      ebx, ebp
    mov      r12, qword ptr [rsp + 64]
    add      ebx, edi
    mov      dword ptr [rsp + 32], esi
    lea      rdx, [win_app_update_unavailable]
    mov      rcx, r15
    mov      r8d, r12d
    mov      r9d, ebx
    call     layout_info
    test     eax, eax
    je       L_do_ui_px_4
    mov      edi, eax
    mov      ecx, 16
    call     ui_px
    add      ebx, edi
    add      ebx, eax
L_do_ui_px_4:
    mov      ecx, 36
    call     ui_px
    mov      rcx, qword ptr [rsp + 104]
    sub      ecx, eax
    mov      esi, ecx
    shr      esi, 31
    add      esi, ecx
    sar      esi, 1
    mov      ecx, 36
    call     ui_px
    add      eax, r12d
    add      eax, esi
    mov      dword ptr [rsp + 136], eax
    mov      rdx, qword ptr [win_app_update_check_label]
    mov      r14, qword ptr [rsp + 160]
    mov      dword ptr [rsp + 40], r14d
    mov      dword ptr [rsp + 32], esi
    mov      rcx, r15
    mov      r8d, r12d
    mov      r9d, ebx
    call     place
    mov      ecx, 6
    call     ui_px
    lea      r13d, [rbx + r14]
    lea      ebp, [rax + r13]
    mov      rdx, qword ptr [win_app_update_check_toggle]
    mov      r12, qword ptr [rsp + 144]
    mov      dword ptr [rsp + 40], r12d
    mov      eax, dword ptr [rsp + 72]
    mov      dword ptr [rsp + 32], eax
    mov      rcx, r15
    mov      r8, qword ptr [rsp + 64]
    mov      r9d, ebp
    call     place
    mov      ecx, 4
    call     ui_px
    lea      edi, [rax + r12]
    add      edi, ebp
    mov      rbp, qword ptr [rsp + 64]
    mov      rdx, qword ptr [win_app_update_check_note]
    mov      dword ptr [rsp + 32], esi
    mov      rcx, r15
    mov      r8d, ebp
    mov      r9d, edi
    call     place_text
    add      edi, eax
    mov      rdx, qword ptr [win_app_update_install_label]
    mov      dword ptr [rsp + 40], r14d
    mov      dword ptr [rsp + 32], esi
    mov      rcx, r15
    mov      r14d, dword ptr [rsp + 136]
    mov      r8d, r14d
    mov      r9d, ebx
    call     place
    mov      ecx, 6
    call     ui_px
    add      r13d, eax
    mov      rdx, qword ptr [win_app_update_install_toggle]
    mov      dword ptr [rsp + 40], r12d
    mov      eax, dword ptr [rsp + 72]
    mov      dword ptr [rsp + 32], eax
    mov      rcx, r15
    mov      r8d, r14d
    mov      r9d, r13d
    call     place
    mov      ecx, 4
    call     ui_px
    add      r12d, eax
    add      r12d, r13d
    mov      rdx, qword ptr [win_app_update_install_note]
    mov      dword ptr [rsp + 32], esi
    mov      rcx, r15
    mov      r8d, r14d
    mov      r9d, r12d
    call     place_text
    add      r12d, eax
    cmp      edi, r12d
    cmovg    r12d, edi
    mov      ecx, 16
    call     ui_px
    add      r12d, eax
    mov      rsi, qword ptr [rsp + 104]
    mov      dword ptr [rsp + 32], esi
    lea      rdx, [win_app_update_timing]
    mov      rcx, r15
    mov      r8d, ebp
    mov      r9d, r12d
    call     layout_timing
    mov      ebx, eax
    mov      rdx, qword ptr [win_app_update_next]
    mov      dword ptr [rsp + 32], esi
    mov      rcx, r15
    mov      r8d, ebp
    mov      r9d, eax
    call     place_text
    test     eax, eax
    je       L_do_ui_text_size_2
    mov      edi, eax
    mov      ecx, 16
    call     ui_px
    add      edi, ebx
    add      edi, eax
    mov      ebx, edi
L_do_ui_text_size_2:
    mov      esi, dword ptr [rsp + 76]
    mov      rcx, qword ptr [win_app_update_check]
    call     ui_text_size
    mov      rdi, rax
    mov      ecx, 24
    call     ui_px
    mov      ebp, eax
    add      ebp, edi
    mov      rdx, qword ptr [win_app_update_check]
    mov      dword ptr [rsp + 40], esi
    mov      dword ptr [rsp + 32], ebp
    mov      rcx, r15
    mov      rdi, qword ptr [rsp + 64]
    mov      r8d, edi
    mov      r9d, ebx
    call     place
    mov      ecx, 12
    call     ui_px
    mov      r14d, eax
    add      r14d, edi
    add      r14d, ebp
    mov      rcx, qword ptr [win_app_update_install]
    mov      edx, -16
    call     qword ptr [__imp_GetWindowLongW]
    bt       eax, 28
    mov      r12, qword ptr [rsp + 104]
    jae      L_do_ui_px_5
    mov      rcx, qword ptr [win_app_update_install]
    call     ui_text_size
    mov      rdi, rax
    mov      ecx, 24
    call     ui_px
    mov      ebp, eax
    add      ebp, edi
    mov      rdx, qword ptr [win_app_update_install]
    mov      dword ptr [rsp + 40], esi
    mov      dword ptr [rsp + 32], ebp
    mov      rcx, r15
    mov      r8d, r14d
    mov      r9d, ebx
    call     place
    mov      ecx, 12
    call     ui_px
    add      eax, ebp
    add      r14d, eax
L_do_ui_px_5:
    mov      ecx, 22
    call     ui_px
    mov      edi, eax
    mov      ecx, 22
    call     ui_px
    mov      ebp, eax
    mov      ecx, 22
    call     ui_px
    mov      ecx, esi
    sub      ecx, eax
    mov      r9d, ecx
    shr      r9d, 31
    add      r9d, ecx
    sar      r9d, 1
    add      r9d, ebx
    mov      rdx, qword ptr [win_app_update_ring]
    mov      dword ptr [rsp + 40], edi
    mov      dword ptr [rsp + 32], ebp
    mov      rcx, r15
    mov      r8d, r14d
    call     place
    add      ebx, esi
    mov      ecx, 16
    call     ui_px
    lea      r9d, [rax + rbx]
    mov      rdx, qword ptr [win_app_update_status]
    mov      dword ptr [rsp + 32], r12d
    mov      rcx, r15
    mov      r14, qword ptr [rsp + 64]
    mov      r8d, r14d
    call     place_text
    test     eax, eax
    je       L_do_ui_px_6
    mov      edi, eax
    mov      ecx, 16
    call     ui_px
    add      edi, ebx
    add      edi, eax
    mov      ebx, edi
L_do_ui_px_6:
    mov      rsi, qword ptr [rsp + 128]
    add      ebx, esi
    movsxd   rax, dword ptr [rsp + 96]
    shl      rax, 5
    mov      rcx, qword ptr [rsp + 152]
    mov      dword ptr [rcx + rax + 16], ebx
    mov      ecx, 18
    call     ui_px
    mov      edi, eax
    add      edi, ebx
    xor      eax, eax
    ; Radarr and Sonarr connections.
    mov      dword ptr [rsp + 48], eax
    mov      dword ptr [rsp + 40], eax
    mov      eax, dword ptr [rsp + 92]
    mov      dword ptr [rsp + 32], eax
    mov      qword ptr [rsp + 56], 0
    mov      rcx, r15
    xor      edx, edx
    mov      r8, qword ptr [rsp + 112]
    mov      r9d, edi
    call     add_decor
    mov      dword ptr [rsp + 168], eax
    add      edi, esi
    mov      rdx, qword ptr [win_connections_title]
    mov      dword ptr [rsp + 32], r12d
    mov      rcx, r15
    mov      r8d, r14d
    mov      r9d, edi
    call     place_text
    mov      ebx, eax
    mov      ecx, 16
    call     ui_px
    mov      rsi, r14
    mov      ebp, eax
    add      ebp, edi
    add      ebp, ebx
    mov      rdx, qword ptr [win_connections_intro]
    mov      dword ptr [rsp + 32], r12d
    mov      rcx, r15
    mov      r8d, esi
    mov      r9d, ebp
    call     place_text
    mov      edi, eax
    mov      ecx, 16
    call     ui_px
    mov      r14d, eax
    add      r14d, ebp
    add      r14d, edi
    mov      rdx, qword ptr [win_connections_help]
    mov      dword ptr [rsp + 32], r12d
    mov      rcx, r15
    mov      r8d, esi
    mov      r9d, r14d
    call     place_text
    mov      edi, eax
    mov      ecx, 16
    call     ui_px
    mov      ebx, eax
    add      ebx, r14d
    add      ebx, edi
    mov      ecx, 20
    call     ui_px
    mov      ecx, r12d
    sub      ecx, eax
    mov      r14d, ecx
    shr      r14d, 31
    add      r14d, ecx
    sar      r14d, 1
    mov      ecx, 20
    call     ui_px
    mov      r15d, eax
    add      r15d, esi
    add      r15d, r14d
    mov      rcx, qword ptr [win_radarr_key_show]
    call     ui_text_size
    mov      rdi, rax
    mov      ecx, 24
    call     ui_px
    add      eax, edi
    mov      rcx, qword ptr [win_radarr_url_label]
    lea      rbp, [rsp + 240]
    mov      qword ptr [rbp], rcx
    mov      rcx, qword ptr [win_radarr_key_label]
    mov      qword ptr [rbp + 8], rcx
    mov      rcx, qword ptr [win_sonarr_url_label]
    mov      qword ptr [rbp + 16], rcx
    mov      rcx, qword ptr [win_sonarr_key_label]
    mov      qword ptr [rbp + 24], rcx
    mov      rcx, qword ptr [win_radarr_url]
    lea      r12, [rsp + 192]
    mov      qword ptr [r12], rcx
    movups   xmm0, xmmword ptr [win_radarr_key]
    movups   xmmword ptr [r12 + 8], xmm0
    mov      rcx, qword ptr [win_sonarr_url]
    mov      qword ptr [r12 + 24], rcx
    movups   xmm0, xmmword ptr [win_sonarr_key]
    movups   xmmword ptr [r12 + 32], xmm0
    mov      rcx, qword ptr [win_radarr_key_status]
    lea      r8, [rsp + 184]
    mov      qword ptr [r8], rcx
    mov      rcx, qword ptr [win_sonarr_key_status]
    lea      rdx, [rsp + 176]
    mov      qword ptr [rdx], rcx
    mov      qword ptr [rsp + 96], r14
    mov      qword ptr [rsp + 136], r15
    lea      ecx, [r15 + r14]
    mov      dword ptr [rsp + 124], eax
    sub      ecx, eax
    mov      dword ptr [rsp + 172], ecx
    mov      al, 1
    mov      r15, qword ptr [rsp + 160]
    mov      rsi, qword ptr [rsp + 96]
    mov      r14, qword ptr [rsp + 80]
    mov      r13, qword ptr [rsp + 64]
    mov      rdi, qword ptr [rsp + 136]
L_do_place_2:
    mov      qword ptr [rsp + 144], r8
    mov      dword ptr [rsp + 72], eax
    mov      rdx, qword ptr [rbp]
    mov      dword ptr [rsp + 40], r15d
    mov      dword ptr [rsp + 32], esi
    mov      rcx, r14
    mov      r8d, r13d
    mov      r9d, ebx
    call     place
    mov      rdx, qword ptr [rbp + 8]
    mov      dword ptr [rsp + 40], r15d
    mov      dword ptr [rsp + 32], esi
    mov      rcx, r14
    mov      r8d, edi
    mov      r9d, ebx
    call     place
    mov      ecx, 6
    call     ui_px
    add      ebx, r15d
    mov      ebp, ebx
    add      ebp, eax
    mov      rdx, qword ptr [r12]
    mov      dword ptr [rsp + 32], esi
    mov      rcx, r14
    mov      r8d, r13d
    mov      r9d, ebp
    call     place_field
    mov      ecx, 8
    call     ui_px
    mov      ebx, dword ptr [rsp + 124]
    add      eax, ebx
    mov      ecx, esi
    sub      ecx, eax
    mov      rdx, qword ptr [r12 + 8]
    mov      dword ptr [rsp + 32], ecx
    mov      rcx, r14
    mov      r8d, edi
    mov      r9d, ebp
    call     place_field
    mov      rdx, qword ptr [r12 + 16]
    mov      eax, dword ptr [rsp + 76]
    mov      dword ptr [rsp + 40], eax
    mov      dword ptr [rsp + 32], ebx
    mov      rcx, r14
    mov      r8d, dword ptr [rsp + 172]
    mov      r9d, ebp
    call     place
    mov      ecx, 32
    call     ui_px
    mov      r12d, eax
    mov      ecx, 12
    call     ui_px
    mov      ebx, eax
    add      ebx, r12d
    add      ebx, ebp
    mov      rax, qword ptr [rsp + 144]
    mov      rdx, qword ptr [rax]
    mov      rax, qword ptr [rsp + 104]
    mov      dword ptr [rsp + 32], eax
    mov      rcx, r14
    mov      r8d, r13d
    mov      r9d, ebx
    call     place_text
    test     eax, eax
    je       L_do_ui_text_size_3
    mov      ebp, eax
    mov      ecx, 16
    call     ui_px
    add      ebx, ebp
    add      ebx, eax
L_do_ui_text_size_3:
    lea      r8, [rsp + 176]
    lea      r12, [rsp + 216]
    lea      rbp, [rsp + 256]
    test     byte ptr [rsp + 72], 1
    mov      eax, 0
    jne      L_do_place_2
    mov      rcx, qword ptr [win_find_keys]
    call     ui_text_size
    mov      r14, rax
    mov      ecx, 24
    call     ui_px
    add      r14d, eax
    mov      rcx, qword ptr [win_save_connections]
    call     ui_text_size
    mov      rdi, rax
    mov      ecx, 24
    call     ui_px
    add      edi, eax
    mov      rdx, qword ptr [win_find_keys]
    mov      r12d, dword ptr [rsp + 76]
    mov      dword ptr [rsp + 40], r12d
    mov      dword ptr [rsp + 32], r14d
    mov      rsi, qword ptr [rsp + 80]
    mov      rcx, rsi
    mov      r15, qword ptr [rsp + 64]
    mov      r8d, r15d
    mov      r9d, ebx
    call     place
    mov      ecx, 12
    call     ui_px
    add      eax, r15d
    add      r14d, eax
    mov      rdx, qword ptr [win_save_connections]
    mov      dword ptr [rsp + 40], r12d
    mov      dword ptr [rsp + 32], edi
    mov      rcx, rsi
    mov      r8d, r14d
    mov      r9d, ebx
    call     place
    mov      ecx, 12
    call     ui_px
    add      edi, eax
    add      edi, r14d
    mov      ecx, 22
    call     ui_px
    mov      ebp, eax
    mov      ecx, 22
    call     ui_px
    mov      r14d, eax
    mov      ecx, 22
    call     ui_px
    mov      ecx, r12d
    sub      ecx, eax
    mov      r9d, ecx
    shr      r9d, 31
    add      r9d, ecx
    sar      r9d, 1
    add      r9d, ebx
    mov      rdx, qword ptr [win_key_search_ring]
    mov      dword ptr [rsp + 40], ebp
    mov      dword ptr [rsp + 32], r14d
    mov      rcx, rsi
    mov      r8d, edi
    call     place
    add      ebx, r12d
    mov      ecx, 16
    call     ui_px
    lea      r9d, [rax + rbx]
    mov      rdx, qword ptr [win_key_search_status]
    mov      rax, qword ptr [rsp + 104]
    mov      dword ptr [rsp + 32], eax
    mov      rcx, rsi
    mov      r8d, r15d
    call     place_text
    test     eax, eax
    je       L_do_ui_px_7
    mov      edi, eax
    mov      ecx, 16
    call     ui_px
    add      edi, ebx
    add      edi, eax
    mov      ebx, edi
L_do_ui_px_7:
    mov      r13d, dword ptr [rsp + 92]
    mov      r15, qword ptr [rsp + 128]
    add      ebx, r15d
    movsxd   rax, dword ptr [rsp + 168]
    shl      rax, 5
    mov      rcx, qword ptr [rsp + 152]
    mov      dword ptr [rcx + rax + 16], ebx
    mov      ecx, 18
    call     ui_px
    mov      ebp, eax
    add      ebp, ebx
    xor      eax, eax
    ; Pulsarr installation.
    mov      dword ptr [rsp + 48], eax
    mov      dword ptr [rsp + 40], eax
    mov      dword ptr [rsp + 32], r13d
    mov      qword ptr [rsp + 56], 0
    mov      rcx, rsi
    xor      edx, edx
    mov      r8, qword ptr [rsp + 112]
    mov      r9d, ebp
    call     add_decor
    mov      dword ptr [rsp + 72], eax
    add      ebp, r15d
    mov      rdx, qword ptr [win_pulsarr_title]
    mov      r12, qword ptr [rsp + 104]
    mov      dword ptr [rsp + 32], r12d
    mov      rcx, rsi
    mov      rdi, qword ptr [rsp + 64]
    mov      r8d, edi
    mov      r9d, ebp
    call     place_text
    mov      ebx, eax
    mov      ecx, 16
    call     ui_px
    mov      r14d, eax
    add      r14d, ebp
    add      r14d, ebx
    mov      rdx, qword ptr [win_pulsarr_description]
    mov      dword ptr [rsp + 32], r12d
    mov      rcx, rsi
    mov      r8d, edi
    mov      r9d, r14d
    call     place_text
    mov      ebx, eax
    mov      ecx, 16
    call     ui_px
    mov      ebp, eax
    add      ebp, r14d
    add      ebp, ebx
    mov      dword ptr [rsp + 32], r12d
    lea      rdx, [win_pulsarr_setup]
    mov      rcx, rsi
    mov      r8d, edi
    mov      r9d, ebp
    call     layout_info
    add      ebp, r15d
    add      ebp, eax
    movsxd   rax, dword ptr [rsp + 72]
    shl      rax, 5
    mov      rcx, qword ptr [rsp + 152]
    mov      dword ptr [rcx + rax + 16], ebp
    mov      ecx, 18
    call     ui_px
    mov      edi, eax
    add      edi, ebp
    mov      dword ptr [rsp + 32], r13d
    lea      rdx, [win_administrator]
    mov      rcx, rsi
    mov      r8, qword ptr [rsp + 112]
    mov      r9d, edi
    call     layout_info
    test     eax, eax
    je       L_do_place_text
    mov      ebx, eax
    mov      ecx, 18
    call     ui_px
    add      edi, ebx
    add      edi, eax
L_do_place_text:
    mov      rdx, qword ptr [win_settings_status]
    mov      dword ptr [rsp + 32], r13d
    mov      rcx, rsi
    mov      r8, qword ptr [rsp + 112]
    mov      r9d, edi
    call     place_text
    test     eax, eax
    je       L_do_ui_text_size_4
    mov      ebx, eax
    mov      ecx, 18
    call     ui_px
    add      ebx, edi
    add      ebx, eax
    mov      edi, ebx
L_do_ui_text_size_4:
    mov      rcx, qword ptr [win_exit_button]
    call     ui_text_size
    mov      rbx, rax
    mov      ecx, 24
    call     ui_px
    add      eax, ebx
    mov      rdx, qword ptr [win_exit_button]
    mov      ebp, dword ptr [rsp + 76]
    mov      dword ptr [rsp + 40], ebp
    mov      dword ptr [rsp + 32], eax
    mov      rcx, rsi
    mov      rbx, qword ptr [rsp + 112]
    mov      r8d, ebx
    mov      r9d, edi
    call     place
    mov      ecx, 18
    call     ui_px
    add      ebp, eax
    add      ebp, edi
    mov      rdx, qword ptr [win_version_text]
    mov      dword ptr [rsp + 32], r13d
    mov      rcx, rsi
    mov      r8d, ebx
    mov      r9d, ebp
    call     place_text
    mov      edi, eax
    mov      ecx, 24
    call     ui_px
    add      eax, ebp
    add      eax, edi
    mov      dword ptr [rsi + 12], eax
    mov      rax, qword ptr [rsp + 272]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 280
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 272]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
layout_settings ENDP

; update_scroll_bar(Panel *panel)
update_scroll_bar PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 88
    .endprolog
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 80], rax
    mov      rcx, qword ptr [rcx]
    lea      rdi, [rsp + 64]
    mov      rdx, rdi
    call     qword ptr [__imp_GetClientRect]
    mov      rax, 0F0000001Ch
    lea      r8, [rsp + 36]
    mov      qword ptr [r8], rax
    xor      eax, eax
    mov      dword ptr [r8 + 8], eax
    mov      ecx, dword ptr [rsi + 12]
    dec      ecx
    test     ecx, ecx
    cmovle   ecx, eax
    mov      dword ptr [r8 + 12], ecx
    mov      ecx, dword ptr [rdi + 12]
    mov      dword ptr [r8 + 16], ecx
    mov      ecx, dword ptr [rsi + 8]
    mov      dword ptr [r8 + 20], ecx
    mov      dword ptr [r8 + 24], eax
    mov      rcx, qword ptr [rsi]
    mov      edx, 1
    mov      r9d, 1
    call     qword ptr [__imp_SetScrollInfo]
    mov      rax, qword ptr [rsp + 80]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 88
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 80]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
update_scroll_bar ENDP

; layout_info(Panel *panel, InfoBar *bar, int x, int y, int width) -> int
layout_info PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 104
    .endprolog
    mov      dword ptr [rsp + 84], r9d
    mov      qword ptr [rsp + 88], rcx
    xor      ebx, ebx
    cmp      byte ptr [rdx + 28], 1
    jne      L_return
    mov      r12d, r8d
    mov      rdi, rdx
    mov      r13d, dword ptr [rsp + 208]
    mov      ecx, 13
    call     ui_px
    mov      r14d, eax
    mov      ecx, 16
    call     ui_px
    mov      esi, eax
    add      esi, r12d
    mov      ecx, 18
    call     ui_px
    mov      ebx, eax
    mov      ecx, 12
    call     ui_px
    mov      r15d, eax
    add      r15d, ebx
    add      r15d, esi
    mov      rcx, qword ptr [rdi + 16]
    test     rcx, rcx
    je       L_do_ui_px
    call     ui_text_size
    mov      rbx, rax
    mov      ecx, 24
    call     ui_px
    mov      ebp, eax
    mov      ecx, 16
    call     ui_px
    mov      esi, eax
    add      ebp, ebx
    je       L_next
    mov      ecx, 16
    call     ui_px
    add      eax, ebp
    mov      dword ptr [rsp + 76], 0
    jmp      L_do_ui_text_height
L_do_ui_px:
    mov      ecx, 16
    call     ui_px
    mov      esi, eax
L_next:
    xor      ebp, ebp
    mov      al, 1
    mov      dword ptr [rsp + 76], eax
    xor      eax, eax
L_do_ui_text_height:
    add      esi, eax
    add      r13d, r12d
    add      esi, r15d
    mov      dword ptr [rsp + 96], r13d
    sub      r13d, esi
    mov      rcx, qword ptr [rdi]
    mov      edx, r13d
    call     ui_text_height
    mov      esi, eax
    mov      rcx, qword ptr [rdi + 8]
    mov      edx, r13d
    call     ui_text_height
    test     esi, esi
    setne    dl
    mov      dword ptr [rsp + 80], eax
    test     eax, eax
    setne    cl
    and      cl, dl
    xor      ebx, ebx
    cmp      cl, 1
    jne      L_do_ui_px_2
    mov      ecx, 2
    call     ui_px
    mov      ebx, eax
L_do_ui_px_2:
    lea      eax, [rsi + 2*r14]
    add      ebx, dword ptr [rsp + 80]
    add      ebx, eax
    cmp      byte ptr [rsp + 76], 0
    mov      dword ptr [rsp + 100], ebp
    jne      L_next_2
    mov      ecx, 32
    call     ui_px
    mov      rbp, r12
    mov      r12d, eax
    mov      ecx, 16
    call     ui_px
    add      eax, r12d
    mov      r12, rbp
    cmp      ebx, eax
    jge      L_next_2
    mov      ecx, 32
    call     ui_px
    mov      r12d, eax
    mov      ecx, 16
    call     ui_px
    mov      ebx, eax
    add      ebx, r12d
    mov      r12, rbp
L_next_2:
    mov      eax, dword ptr [rdi + 24]
    mov      dword ptr [rsp + 48], eax
    mov      dword ptr [rsp + 40], ebx
    mov      eax, dword ptr [rsp + 208]
    mov      dword ptr [rsp + 32], eax
    mov      qword ptr [rsp + 56], 0
    mov      rbp, qword ptr [rsp + 88]
    mov      rcx, rbp
    mov      edx, 1
    mov      r8d, r12d
    mov      r12d, dword ptr [rsp + 84]
    mov      r9d, r12d
    call     add_decor
    add      r14d, r12d
    mov      rdx, qword ptr [rdi]
    mov      dword ptr [rsp + 40], esi
    mov      dword ptr [rsp + 32], r13d
    mov      rcx, rbp
    mov      r8d, r15d
    mov      r9d, r14d
    call     place
    add      r14d, esi
    test     esi, esi
    je       L_test_action_width
    mov      ecx, 2
    call     ui_px
    jmp      L_do_place
L_test_action_width:
    xor      eax, eax
L_do_place:
    add      r14d, eax
    mov      rdx, qword ptr [rdi + 8]
    mov      eax, dword ptr [rsp + 80]
    mov      dword ptr [rsp + 40], eax
    mov      dword ptr [rsp + 32], r13d
    mov      rcx, qword ptr [rsp + 88]
    mov      r8d, r15d
    mov      r9d, r14d
    call     place
    cmp      byte ptr [rsp + 76], 0
    jne      L_return
    mov      ecx, 32
    call     ui_px
    mov      esi, eax
    mov      ecx, 32
    call     ui_px
    mov      ecx, ebx
    sub      ecx, eax
    mov      ebp, ecx
    shr      ebp, 31
    add      ebp, ecx
    sar      ebp, 1
    add      ebp, dword ptr [rsp + 84]
    mov      ecx, 16
    call     ui_px
    mov      ecx, dword ptr [rsp + 100]
    add      eax, ecx
    mov      r8d, dword ptr [rsp + 96]
    sub      r8d, eax
    mov      rdx, qword ptr [rdi + 16]
    mov      dword ptr [rsp + 40], esi
    mov      dword ptr [rsp + 32], ecx
    mov      rcx, qword ptr [rsp + 88]
    mov      r9d, ebp
    call     place
L_return:
    mov      eax, ebx
    add      rsp, 104
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
layout_info ENDP

; place(Panel *panel, HWND control, int x, int y, int width, int height)
; A null panel means a child of the main window. A negative height denotes a
; combo, where Windows chooses the closed height and we size only its list.
place PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 96
    .endprolog
    mov      edi, r8d
    mov      esi, r9d
    mov      rbx, rdx
    mov      r12d, dword ptr [rsp + 192]
    mov      r13d, dword ptr [rsp + 200]
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 88], rax
    xor      r14d, r14d
    test     rcx, rcx
    je       main_child
    sub      esi, dword ptr [rcx + 8]
    mov      rax, qword ptr [win_batch]
    test     rax, rax
    je       single_child
    cmp      qword ptr [rax], rcx
    jne      single_child
    mov      r14, rax
    lea      r15, [rax + 16]
    jmp      check_rect
single_child:
    mov      rcx, qword ptr [rcx]
    jmp      get_origin
main_child:
    mov      rcx, qword ptr [win_window]
get_origin:
    lea      r15, [rsp + 64]
    mov      qword ptr [r15], 0
    mov      rdx, r15
    call     qword ptr [__imp_ClientToScreen]
check_rect:
    mov      rcx, rbx
    lea      rdx, [rsp + 72]
    call     qword ptr [__imp_GetWindowRect]
    mov      eax, dword ptr [rsp + 84]
    sub      eax, dword ptr [rsp + 76]
    test     r13d, r13d
    js       center_combo
    cmp      eax, r13d
    jne      changed
    jmp      check_origin
center_combo:
    mov      ecx, 32
    call     ui_px
    sub      eax, dword ptr [rsp + 84]
    add      eax, dword ptr [rsp + 76]
    mov      edx, eax
    shr      edx, 31
    add      eax, edx
    sar      eax, 1
    add      esi, eax
check_origin:
    mov      eax, dword ptr [rsp + 72]
    sub      eax, dword ptr [r15]
    cmp      eax, edi
    jne      changed
    mov      eax, dword ptr [rsp + 76]
    sub      eax, dword ptr [r15 + 4]
    cmp      eax, esi
    jne      changed
    mov      eax, dword ptr [rsp + 80]
    sub      eax, dword ptr [rsp + 72]
    cmp      eax, r12d
    je       placed
changed:
    test     r13d, r13d
    jns      sized
    mov      ecx, 400
    call     ui_px
    mov      r13d, eax
sized:
    test     r14, r14
    je       move_now
    mov      rcx, qword ptr [r14 + 8]
    cmp      rcx, -1
    je       placed
    test     rcx, rcx
    jne      defer_move
    mov      ecx, 160                     ; room for a full panel including history
    call     qword ptr [__imp_BeginDeferWindowPos]
    test     rax, rax
    je       batch_failed
    mov      rcx, rax
defer_move:
    ; Repaint at the new location instead of copying pixels from an overlapping sibling.
    mov      dword ptr [rsp + 56], 276     ; NOZORDER | NOACTIVATE | NOCOPYBITS
    mov      dword ptr [rsp + 48], r13d
    mov      dword ptr [rsp + 40], r12d
    mov      dword ptr [rsp + 32], esi
    mov      r9d, edi
    xor      r8d, r8d
    mov      rdx, rbx
    call     qword ptr [__imp_DeferWindowPos]
    test     rax, rax
    jne      save_batch
batch_failed:
    mov      rax, -1
save_batch:
    mov      qword ptr [r14 + 8], rax
    jmp      placed
move_now:
    mov      dword ptr [rsp + 48], 276
    mov      dword ptr [rsp + 40], r13d
    mov      dword ptr [rsp + 32], r12d
    mov      rcx, rbx
    xor      edx, edx
    mov      r8d, edi
    mov      r9d, esi
    call     qword ptr [__imp_SetWindowPos]
placed:
    mov      rcx, qword ptr [rsp + 88]
    xor      rcx, rsp
    call     check_stack_cookie
    add      rsp, 96
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
place ENDP

; layout_program(Panel *panel, ProgramRow *row, int x, int y, int width) -> int
layout_program PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 184
    .endprolog
    mov      dword ptr [rsp + 108], r9d
    mov      dword ptr [rsp + 104], r8d
    mov      rdi, rdx
    mov      qword ptr [rsp + 176], rcx
    mov      r14d, dword ptr [rsp + 288]
    mov      ecx, 16
    call     ui_px
    mov      ebx, eax
    mov      ecx, 13
    call     ui_px
    mov      qword ptr [rsp + 72], rax
    mov      ecx, 20
    call     ui_px
    mov      r15d, eax
    mov      ecx, 240
    call     ui_px
    mov      r12d, eax
    mov      ecx, 122
    call     ui_px
    mov      ebp, eax
    mov      ecx, 140
    call     ui_px
    mov      esi, eax
    mov      dword ptr [rsp + 132], eax
    mov      ecx, 120
    call     ui_px
    lea      ecx, [r15 + 2*r15]
    mov      qword ptr [rsp + 88], rbx
    lea      edx, [r12 + 2*rbx]
    sub      r14d, ecx
    mov      dword ptr [rsp + 68], ebp
    add      esi, ebp
    add      esi, edx
    sub      r14d, esi
    cmp      r14d, eax
    cmovle   r14d, eax
    mov      rcx, qword ptr [rdi + 2448]
    mov      edx, r12d
    call     ui_text_height
    mov      esi, eax
    mov      rcx, qword ptr [rdi + 2456]
    mov      qword ptr [rsp + 144], r12
    mov      edx, r12d
    call     ui_text_height
    mov      r13d, eax
    mov      ecx, 5
    call     ui_px
    mov      ebx, eax
    mov      ecx, 7
    call     ui_px
    mov      dword ptr [rsp + 116], eax
    mov      ecx, 1
    call     ui_line_height
    mov      qword ptr [rsp + 80], rax
    mov      rcx, qword ptr [rdi + 2472]
    mov      edx, r14d
    call     ui_text_height
    mov      r12d, eax
    mov      qword ptr [rsp + 152], rdi
    mov      rcx, qword ptr [rdi + 2480]
    mov      dword ptr [rsp + 64], r14d
    mov      edx, r14d
    call     ui_text_height
    mov      edi, eax
    mov      ecx, 6
    call     ui_px
    mov      ebp, eax
    test     edi, edi
    mov      dword ptr [rsp + 120], edi
    je       L_next
    mov      ecx, 6
    call     ui_px
    add      eax, edi
    jmp      L_next_2
L_next:
    xor      eax, eax
L_next_2:
    mov      dword ptr [rsp + 96], r13d
    mov      edi, r13d
    add      edi, esi
    add      edi, ebx
    mov      r14d, esi
    mov      rdx, qword ptr [rsp + 88]
    mov      ebx, dword ptr [rsp + 104]
    add      edx, ebx
    mov      qword ptr [rsp + 88], rdx
    mov      rcx, qword ptr [rsp + 144]
    add      ecx, r15d
    add      ecx, edx
    mov      qword ptr [rsp + 136], rcx
    add      ebp, eax
    mov      qword ptr [rsp + 160], r12
    mov      rax, qword ptr [rsp + 80]
    add      eax, r12d
    add      ebp, eax
    mov      eax, dword ptr [rsp + 68]
    add      eax, r15d
    add      ecx, r15d
    add      ecx, dword ptr [rsp + 64]
    mov      dword ptr [rsp + 112], ecx
    add      eax, ecx
    mov      dword ptr [rsp + 128], eax
    xor      ecx, ecx
    call     ui_line_height
    mov      r12d, eax
    mov      qword ptr [rsp + 168], r12
    mov      ecx, 6
    call     ui_px
    mov      r15d, eax
    add      r15d, r12d
    mov      ecx, 24
    call     ui_px
    add      eax, r15d
    mov      dword ptr [rsp + 100], eax
    cmp      ebp, eax
    mov      r13d, eax
    cmovg    r13d, ebp
    cmp      edi, r13d
    cmovg    r13d, edi
    mov      r15, qword ptr [rsp + 72]
    lea      eax, [r13 + 2*r15]
    mov      dword ptr [rsp + 124], eax
    xor      ecx, ecx
    mov      qword ptr [rsp + 56], rcx
    mov      ecx, dword ptr [rsp + 288]
    mov      dword ptr [rsp + 32], ecx
    mov      dword ptr [rsp + 40], eax
    mov      dword ptr [rsp + 48], 0
    mov      rsi, qword ptr [rsp + 176]
    mov      rcx, rsi
    xor      edx, edx
    mov      r8d, ebx
    mov      ebx, dword ptr [rsp + 108]
    mov      r9d, ebx
    call     add_decor
    mov      rcx, r15
    add      ecx, ebx
    mov      qword ptr [rsp + 72], rcx
    mov      eax, r13d
    sub      eax, edi
    mov      r15d, eax
    shr      r15d, 31
    add      r15d, eax
    sar      r15d, 1
    add      r15d, ecx
    mov      r12, qword ptr [rsp + 152]
    mov      rdx, qword ptr [r12 + 2448]
    mov      dword ptr [rsp + 40], r14d
    mov      rbx, qword ptr [rsp + 144]
    mov      dword ptr [rsp + 32], ebx
    mov      rcx, rsi
    mov      rdi, rsi
    mov      rsi, qword ptr [rsp + 88]
    mov      r8d, esi
    mov      r9d, r15d
    call     place
    mov      ecx, 5
    call     ui_px
    add      r14d, eax
    add      r14d, r15d
    mov      r15, r12
    mov      rdx, qword ptr [r12 + 2456]
    mov      eax, dword ptr [rsp + 96]
    mov      dword ptr [rsp + 40], eax
    mov      dword ptr [rsp + 32], ebx
    mov      r12, rdi
    mov      rcx, rdi
    mov      r8d, esi
    mov      r9d, r14d
    call     place
    mov      eax, r13d
    sub      eax, ebp
    mov      esi, eax
    shr      esi, 31
    add      esi, eax
    sar      esi, 1
    add      esi, dword ptr [rsp + 72]
    mov      rcx, r15
    call     state_color
    mov      ebp, eax
    mov      rax, qword ptr [rsp + 80]
    mov      ebx, dword ptr [rsp + 116]
    sub      eax, ebx
    mov      r15d, eax
    shr      r15d, 31
    add      r15d, eax
    sar      r15d, 1
    mov      ecx, 1
    call     ui_px
    add      r15d, eax
    add      r15d, esi
    xor      eax, eax
    mov      qword ptr [rsp + 56], rax
    mov      dword ptr [rsp + 48], ebp
    mov      dword ptr [rsp + 40], ebx
    mov      dword ptr [rsp + 32], ebx
    mov      rcx, rdi
    mov      edx, 2
    mov      rbp, qword ptr [rsp + 136]
    mov      r8d, ebp
    mov      r9d, r15d
    call     add_decor
    mov      ecx, 8
    call     ui_px
    add      eax, ebx
    mov      r14d, dword ptr [rsp + 64]
    mov      edi, r14d
    sub      edi, eax
    mov      ecx, 8
    call     ui_px
    add      ebx, eax
    add      ebx, ebp
    mov      r15, qword ptr [rsp + 152]
    mov      rdx, qword ptr [r15 + 2464]
    mov      rbp, qword ptr [rsp + 80]
    mov      dword ptr [rsp + 40], ebp
    mov      dword ptr [rsp + 32], edi
    mov      rcx, r12
    mov      r8d, ebx
    mov      r9d, esi
    call     place
    add      esi, ebp
    mov      ecx, 6
    call     ui_px
    lea      r9d, [rax + rsi]
    mov      rdx, qword ptr [r15 + 2472]
    mov      rdi, qword ptr [rsp + 160]
    mov      dword ptr [rsp + 40], edi
    mov      dword ptr [rsp + 32], r14d
    mov      rcx, r12
    mov      rbx, qword ptr [rsp + 136]
    mov      r8d, ebx
    call     place
    mov      ecx, 6
    call     ui_px
    mov      ebp, eax
    mov      ecx, 6
    call     ui_px
    add      ebp, edi
    add      ebp, eax
    add      ebp, esi
    mov      rdx, qword ptr [r15 + 2480]
    mov      eax, dword ptr [rsp + 120]
    mov      dword ptr [rsp + 40], eax
    mov      dword ptr [rsp + 32], r14d
    mov      rcx, r12
    mov      r8d, ebx
    mov      r9d, ebp
    call     place
    sub      r13d, dword ptr [rsp + 100]
    mov      esi, r13d
    shr      esi, 31
    add      esi, r13d
    sar      esi, 1
    add      esi, dword ptr [rsp + 72]
    mov      rdx, qword ptr [r15 + 2488]
    mov      r13, r15
    mov      rdi, qword ptr [rsp + 168]
    mov      dword ptr [rsp + 40], edi
    mov      eax, dword ptr [rsp + 68]
    mov      dword ptr [rsp + 32], eax
    mov      rcx, r12
    mov      r15d, dword ptr [rsp + 112]
    mov      r8d, r15d
    mov      r9d, esi
    call     place
    mov      ecx, 24
    call     ui_px
    mov      ebp, eax
    mov      ecx, 96
    call     ui_px
    mov      r14d, eax
    lea      ebx, [rsi + rdi]
    mov      ecx, 6
    call     ui_px
    lea      r9d, [rax + rbx]
    mov      rdx, qword ptr [r13 + 2496]
    mov      dword ptr [rsp + 40], ebp
    mov      dword ptr [rsp + 32], r14d
    mov      rcx, r12
    mov      r8d, r15d
    call     place
    mov      rdx, qword ptr [r13 + 2504]
    mov      dword ptr [rsp + 40], edi
    mov      eax, dword ptr [rsp + 132]
    mov      dword ptr [rsp + 32], eax
    mov      rcx, r12
    mov      edi, dword ptr [rsp + 128]
    mov      r8d, edi
    mov      r9d, esi
    call     place
    mov      ecx, 24
    call     ui_px
    mov      esi, eax
    mov      ecx, 96
    call     ui_px
    mov      ebp, eax
    mov      ecx, 6
    call     ui_px
    add      ebx, eax
    mov      rdx, qword ptr [r13 + 2512]
    mov      dword ptr [rsp + 40], esi
    mov      dword ptr [rsp + 32], ebp
    mov      rcx, r12
    mov      r8d, edi
    mov      r9d, ebx
    call     place
    mov      eax, dword ptr [rsp + 124]
    add      rsp, 184
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
layout_program ENDP

; add_decor(Panel *panel, DecorKind kind, int x, int y, int width, int height, int detail, HWND control) ->
; int
add_decor PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      rsi, rcx
    movsxd   rcx, dword ptr [rcx + 10264]
    xor      eax, eax
    cmp      rcx, 159
    jg       L_return
    mov      rbx, qword ptr [rsp + 136]
    mov      ebp, dword ptr [rsp + 128]
    mov      r10d, dword ptr [rsp + 120]
    mov      eax, dword ptr [rsp + 112]
    shl      rcx, 5
    xorps    xmm0, xmm0
    lea      rdi, [rsi + rcx]
    add      rdi, 28
    movups   xmmword ptr [rdi - 4], xmm0
    movups   xmmword ptr [rdi + 12], xmm0
    mov      dword ptr [rdi - 4], edx
    add      r10d, r9d
    add      eax, r8d
    mov      dword ptr [rsp + 32], r10d
    mov      rcx, rdi
    mov      edx, r8d
    mov      r8d, r9d
    mov      r9d, eax
    call     qword ptr [__imp_SetRect]
    mov      dword ptr [rdi + 16], ebp
    mov      qword ptr [rdi + 20], rbx
    mov      eax, dword ptr [rsi + 10264]
    lea      ecx, [rax + 1]
    mov      dword ptr [rsi + 10264], ecx
L_return:
    add      rsp, 40
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    ret
add_decor ENDP

; place_text(Panel *panel, HWND label, int x, int y, int width) -> int
place_text PROC PRIVATE FRAME
    ; Places a label wrapped to a width. Returns the height used, which is 0 for a hidden or empty label.
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 56
    .endprolog
    mov      esi, r9d
    mov      edi, r8d
    mov      rbx, rdx
    mov      r14, rcx
    mov      rcx, rdx
    mov      edx, -16
    call     qword ptr [__imp_GetWindowLongW]
    xor      ebp, ebp
    bt       eax, 28
    jae      L_return
    mov      r15d, dword ptr [rsp + 144]
    mov      rcx, rbx
    mov      edx, r15d
    call     ui_text_height
    mov      ebp, eax
    mov      dword ptr [rsp + 40], eax
    mov      dword ptr [rsp + 32], r15d
    mov      rcx, r14
    mov      rdx, rbx
    mov      r8d, edi
    mov      r9d, esi
    call     place
L_return:
    mov      eax, ebp
    add      rsp, 56
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
place_text ENDP

; state_color(const ProgramRow *row) -> COLORREF
state_color PROC PRIVATE
    mov      rdx, qword ptr [rcx]
    mov      eax, 8421504
    cmp      byte ptr [rdx + 4], 1
    jne      L_return
    mov      ecx, dword ptr [rcx + 12]
    dec      ecx
    cmp      ecx, 8
    ja       L_return
    mov      eax, ecx
    lea      rcx, [table_state_color]
    mov      eax, dword ptr [rcx + 4*rax]
L_return:
    ret
state_color ENDP

; fill_time_choices(HWND combo, int count, int saved)
fill_time_choices PROC PRIVATE FRAME
    push_nv  rbx
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    frame_space 120
    .endprolog
    mov      rbx, rcx
    mov      esi, edx
    mov      edi, r8d
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 112], rax
    mov      edx, 326                    ; CB_GETCOUNT
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    test     eax, eax
    jne      choices_done
    ; The drop-down has its own scroll bar. Avoid recalculating and painting its
    ; theme on each insert. The list is still closed and the combo stays enabled.
    mov      qword ptr [rsp + 40], 0
    mov      dword ptr [rsp + 48], 64      ; COMBOBOXINFO shares the label buffer
    lea      rdx, [rsp + 48]
    mov      rcx, rbx
    call     qword ptr [__imp_GetComboBoxInfo]
    test     eax, eax
    je       reserve_choices
    mov      rcx, qword ptr [rsp + 104]    ; hwndList
    test     rcx, rcx
    je       reserve_choices
    mov      qword ptr [rsp + 40], rcx
    lea      rdx, [s_empty]
    mov      r8, rdx
    call     qword ptr [__imp_SetWindowTheme]
    mov      rcx, qword ptr [rsp + 40]
    mov      edx, 11                      ; WM_SETREDRAW
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
reserve_choices:
    mov      rcx, rbx
    mov      edx, 353                    ; CB_INITSTORAGE
    mov      r8d, esi
    mov      r9d, 384
    call     qword ptr [__imp_SendMessageW]
    xor      ebp, ebp
next_choice:
    lea      r8, [s_02d]
    mov      r9d, ebp
    cmp      esi, 24
    jne      format_choice
    lea      r8, [s_d_s]
    lea      rax, [s_am]
    cmp      ebp, 12
    jb       hour_am
    lea      rax, [s_pm]
    sub      r9d, 12
hour_am:
    mov      qword ptr [rsp + 32], rax
    test     r9d, r9d
    jne      format_choice
    mov      r9d, 12
format_choice:
    lea      rcx, [rsp + 48]
    mov      edx, 32
    call     str_fmt
    mov      rcx, rbx
    mov      edx, 323                    ; CB_ADDSTRING
    xor      r8d, r8d
    lea      r9, [rsp + 48]
    call     qword ptr [__imp_SendMessageW]
    cmp      eax, ebp
    jne      reset_choices
    inc      ebp
    cmp      ebp, esi
    jb       next_choice
    mov      rcx, rbx
    mov      edx, 334                    ; CB_SETCURSEL
    mov      r8d, edi
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    jmp      restore_list
reset_choices:
    ; Discard an incomplete list so the next settings refresh can retry.
    mov      rcx, rbx
    mov      edx, 331                    ; CB_RESETCONTENT
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
restore_list:
    mov      rcx, qword ptr [rsp + 40]
    test     rcx, rcx
    je       choices_done
    mov      edx, 11
    mov      r8d, 1
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    mov      rcx, qword ptr [rsp + 40]
    call     ui_theme_scrollbars
choices_done:
    mov      rcx, qword ptr [rsp + 112]
    xor      rcx, rsp
    call     check_stack_cookie
    add      rsp, 120
    pop      rbp
    pop      rdi
    pop      rsi
    pop      rbx
    ret
fill_time_choices ENDP

; layout_timing(Panel *panel, const TimingControls *controls, int cx, int y, int cw) -> int
layout_timing PROC PRIVATE FRAME
    ; Places a set of timing controls. Returns the y below them.
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 72
    .endprolog
    mov      r12d, r9d
    mov      edi, r8d
    mov      r14, rdx
    mov      rbp, rcx
    xor      ecx, ecx
    call     ui_line_height
    mov      esi, eax
    mov      ecx, 24
    call     ui_px
    mov      dword ptr [rsp + 48], eax
    mov      ecx, 195
    call     ui_px
    mov      r13d, eax
    add      r13d, edi
    mov      ecx, 20
    call     ui_px
    add      eax, r13d
    mov      r15, rax
    mov      ecx, 195
    call     ui_px
    mov      rdx, qword ptr [r14 + 8]
    mov      dword ptr [rsp + 40], esi
    mov      dword ptr [rsp + 32], eax
    mov      rcx, rbp
    mov      r8d, edi
    mov      r9d, r12d
    call     place
    mov      ecx, 195
    call     ui_px
    mov      r13d, eax
    lea      ebx, [rsi + r12]
    mov      ecx, 6
    call     ui_px
    lea      r9d, [rax + rbx]
    mov      rdx, qword ptr [r14 + 16]
    mov      dword ptr [rsp + 32], r13d
    mov      rcx, rbp
    mov      dword ptr [rsp + 52], edi
    mov      r8d, edi
    call     place_combo
    mov      rcx, qword ptr [r14 + 32]
    mov      edx, -16
    call     qword ptr [__imp_GetWindowLongW]
    mov      r13d, eax
    mov      ecx, 220
    call     ui_px
    bt       r13d, 28
    mov      qword ptr [rsp + 56], rsi
    jb       L_do_place
    mov      rdx, qword ptr [r14 + 64]
    mov      dword ptr [rsp + 40], esi
    mov      dword ptr [rsp + 32], eax
    mov      rcx, rbp
    mov      rsi, r15
    mov      r8d, esi
    mov      r9d, r12d
    call     place
    mov      ecx, 110
    call     ui_px
    mov      r12d, eax
    mov      ecx, 6
    call     ui_px
    lea      r9d, [rax + rbx]
    mov      rdx, qword ptr [r14 + 72]
    mov      dword ptr [rsp + 32], r12d
    mov      rcx, rbp
    mov      r8d, esi
    call     place_combo
    mov      edi, 80
    mov      r12d, 118
    mov      ecx, 80
    jmp      L_do_ui_px
L_do_place:
    mov      rdx, qword ptr [r14 + 24]
    mov      dword ptr [rsp + 40], esi
    mov      dword ptr [rsp + 32], eax
    mov      rcx, rbp
    mov      rsi, r15
    mov      r8d, esi
    mov      r9d, r12d
    call     place
    mov      ecx, 100
    call     ui_px
    mov      r12d, eax
    mov      ecx, 6
    call     ui_px
    lea      r9d, [rax + rbx]
    mov      rdx, qword ptr [r14 + 32]
    mov      dword ptr [rsp + 32], r12d
    mov      rcx, rbp
    mov      r8d, esi
    call     place_field
    mov      ecx, 32
    call     ui_px
    mov      edi, eax
    mov      ecx, 36
    call     ui_px
    mov      r13d, eax
    mov      ecx, 6
    call     ui_px
    lea      r12d, [rax + rbx]
    mov      ecx, 106
    call     ui_px
    lea      r8d, [rax + r15]
    mov      rdx, qword ptr [r14 + 40]
    mov      dword ptr [rsp + 40], edi
    mov      dword ptr [rsp + 32], r13d
    mov      rcx, rbp
    mov      r9d, r12d
    call     place
    mov      ecx, 32
    call     ui_px
    mov      edi, eax
    mov      ecx, 36
    call     ui_px
    mov      r13d, eax
    mov      ecx, 6
    call     ui_px
    lea      r12d, [rax + rbx]
    mov      ecx, 148
    call     ui_px
    lea      r8d, [rax + r15]
    mov      rdx, qword ptr [r14 + 48]
    mov      dword ptr [rsp + 40], edi
    mov      dword ptr [rsp + 32], r13d
    mov      rcx, rbp
    mov      r9d, r12d
    call     place
    mov      edi, 56
    mov      r12d, 192
    mov      ecx, 120
L_do_ui_px:
    call     ui_px
    mov      r13d, eax
    mov      ecx, 6
    call     ui_px
    lea      r15d, [rax + rbx]
    mov      ecx, r12d
    call     ui_px
    add      esi, eax
    mov      rdx, qword ptr [r14 + rdi]
    mov      dword ptr [rsp + 32], r13d
    mov      rcx, rbp
    mov      r8d, esi
    mov      r9d, r15d
    call     place_combo
    mov      ecx, 6
    call     ui_px
    mov      r12d, eax
    mov      ecx, 32
    call     ui_px
    mov      r15d, eax
    mov      ecx, 16
    call     ui_px
    add      r15d, r12d
    add      r15d, ebx
    add      r15d, eax
    mov      rcx, qword ptr [r14 + 88]
    mov      edx, -16
    call     qword ptr [__imp_GetWindowLongW]
    bt       eax, 28
    jae      L_return
    mov      edi, dword ptr [rsp + 176]
    mov      rdx, qword ptr [r14 + 88]
    mov      rsi, qword ptr [rsp + 56]
    mov      dword ptr [rsp + 40], esi
    mov      dword ptr [rsp + 32], edi
    mov      rcx, rbp
    mov      ebx, dword ptr [rsp + 52]
    mov      r8d, ebx
    mov      r9d, r15d
    call     place
    mov      ecx, 6
    call     ui_px
    add      esi, r15d
    add      esi, eax
    add      edi, ebx
    mov      dword ptr [rsp + 56], edi
    xor      edi, edi
    mov      r15d, ebx
    mov      qword ptr [rsp + 64], rbp
L_next:
    mov      eax, dword ptr [win_first_day]
    add      eax, edi
    cdqe
    imul     rcx, rax, -1840700269
    shr      rcx, 32
    add      ecx, eax
    mov      edx, ecx
    shr      edx, 31
    sar      ecx, 2
    add      ecx, edx
    lea      edx, [8*rcx]
    sub      ecx, edx
    add      ecx, eax
    movsxd   rax, ecx
    mov      rbp, r14
    mov      r12, qword ptr [r14 + 8*rax + 96]
    mov      ecx, 28
    call     ui_px
    mov      r14d, eax
    mov      rcx, r12
    call     ui_text_size
    mov      rbx, rax
    mov      ecx, 18
    call     ui_px
    mov      r13d, eax
    add      r13d, r14d
    add      r13d, ebx
    ; Day names are long in some languages, so the row wraps.
    cmp      r15d, dword ptr [rsp + 52]
    jle      L_next_2
    lea      eax, [r15 + r13]
    cmp      eax, dword ptr [rsp + 56]
    mov      rbx, rsi
    jle      L_branch
    mov      ecx, 6
    call     ui_px
    mov      ecx, dword ptr [rsp + 48]
    add      ebx, ecx
    add      ebx, eax
    mov      eax, dword ptr [rsp + 52]
    mov      r15d, eax
    mov      r14, rbp
    jmp      L_do_place_2
L_branch:
    mov      r14, rbp
    jmp      L_next_3
L_next_2:
    mov      r14, rbp
    mov      rbx, rsi
L_next_3:
    mov      ecx, dword ptr [rsp + 48]
L_do_place_2:
    mov      dword ptr [rsp + 40], ecx
    mov      dword ptr [rsp + 32], r13d
    mov      rcx, qword ptr [rsp + 64]
    mov      rdx, r12
    mov      r8d, r15d
    mov      rsi, rbx
    mov      r9d, ebx
    call     place
    add      r15d, r13d
    inc      edi
    cmp      edi, 7
    jne      L_next
    mov      ecx, 16
    call     ui_px
    add      esi, dword ptr [rsp + 48]
    add      esi, eax
    mov      r15d, esi
L_return:
    mov      eax, r15d
    add      rsp, 72
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
layout_timing ENDP

; place_field(Panel *panel, HWND edit, int x, int y, int width)
place_field PROC PRIVATE FRAME
    ; A text box: a frame painted by the tab, with the borderless edit control inside it.
    push_nv  r15
    push_nv  r14
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 64
    .endprolog
    mov      r14d, r9d
    mov      esi, r8d
    mov      rdi, rdx
    mov      rbx, rcx
    mov      r12d, dword ptr [rsp + 160]
    xor      ecx, ecx
    call     ui_line_height
    mov      ebp, eax
    mov      ecx, 32
    call     ui_px
    mov      qword ptr [rsp + 56], rdi
    mov      dword ptr [rsp + 40], eax
    mov      dword ptr [rsp + 32], r12d
    mov      dword ptr [rsp + 48], 0
    mov      rcx, rbx
    mov      edx, 3
    mov      r8d, esi
    mov      r9d, r14d
    call     add_decor
    mov      ecx, 20
    call     ui_px
    sub      r12d, eax
    mov      ecx, 32
    call     ui_px
    sub      eax, ebp
    mov      r15d, eax
    shr      r15d, 31
    add      r15d, eax
    sar      r15d, 1
    add      r15d, r14d
    mov      ecx, 10
    call     ui_px
    add      esi, eax
    mov      dword ptr [rsp + 40], ebp
    mov      dword ptr [rsp + 32], r12d
    mov      rcx, rbx
    mov      rdx, rdi
    mov      r8d, esi
    mov      r9d, r15d
    call     place
    nop
    add      rsp, 64
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r14
    pop      r15
    ret
place_field ENDP

; place_combo(Panel *panel, HWND combo, int x, int y, int width)
place_combo PROC PRIVATE FRAME
    frame_space 56
    .endprolog
    mov      eax, dword ptr [rsp + 96]
    mov      dword ptr [rsp + 32], eax
    mov      dword ptr [rsp + 40], -1
    call     place
    add      rsp, 56
    ret
place_combo ENDP

; request_layout(void)
request_layout PROC PRIVATE FRAME
    frame_space 40
    .endprolog
    mov      al, byte ptr [win_layout_pending]
    or       al, byte ptr [win_initializing]
    mov      rcx, qword ptr [win_window]
    test     rcx, rcx
    sete     dl
    or       dl, al
    test     dl, 1
    jne      L_return
    mov      edx, WM_APP_LAYOUT
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_PostMessageW]
    test     eax, eax
    setne    byte ptr [win_layout_pending]
L_return:
    add      rsp, 40
    ret
request_layout ENDP

; pulsarr_key_thread(LPVOID parameter) -> DWORD WINAPI
pulsarr_key_thread PROC PRIVATE FRAME
    push_nv  rsi
    frame_space 32
    .endprolog
    mov      rsi, rcx
    lea      rdx, [rcx + 2200]
    xor      ecx, ecx
    call     discover_pulsarr_api_key
    mov      rcx, qword ptr [win_window]
    mov      edx, WM_APP_PULSARR_KEY
    xor      r8d, r8d
    mov      r9, rsi
    call     qword ptr [__imp_PostMessageW]
    test     eax, eax
    jne      L_return
    mov      r8d, 6450
    mov      rcx, rsi
    xor      edx, edx
    call     fill_bytes
    mov      rcx, rsi
    call     xfree
L_return:
    xor      eax, eax
    add      rsp, 32
    pop      rsi
    ret
pulsarr_key_thread ENDP

; enable_control(HWND control, bool enabled)
enable_control PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      ebx, edx
    mov      rsi, rcx
    call     qword ptr [__imp_IsWindowEnabled]
    test     eax, eax
    sete     al
    xor      al, bl
    je       L_return
    add      rsp, 40
    pop      rbx
    pop      rsi
    ret
L_return:
    movzx    edx, bl
    mov      rcx, rsi
    add      rsp, 40
    pop      rbx
    pop      rsi
    db       48h                 ; REX.W marks a tail call for the Windows unwinder.
    jmp      qword ptr [__imp_EnableWindow]
enable_control ENDP

; enable_timing(const TimingControls *controls, bool enabled)
enable_timing PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      ebx, edx
    mov      rsi, rcx
    mov      rcx, qword ptr [rcx + 16]
    call     enable_control
    mov      rcx, qword ptr [rsi + 32]
    mov      edx, ebx
    call     enable_control
    mov      rcx, qword ptr [rsi + 40]
    mov      edx, ebx
    call     enable_control
    mov      rcx, qword ptr [rsi + 48]
    mov      edx, ebx
    call     enable_control
    mov      rcx, qword ptr [rsi + 56]
    mov      edx, ebx
    call     enable_control
    mov      rcx, qword ptr [rsi + 72]
    mov      edx, ebx
    call     enable_control
    mov      rcx, qword ptr [rsi + 80]
    mov      edx, ebx
    call     enable_control
    xor      edi, edi
L_do_enable_control:
    mov      rcx, qword ptr [rsi + 8*rdi + 96]
    mov      edx, ebx
    call     enable_control
    inc      rdi
    cmp      rdi, 7
    jne      L_do_enable_control
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    ret
enable_timing ENDP

; next_app_update_check(void) -> int64_t
next_app_update_check PROC PRIVATE FRAME
    ; When the next automatic check for a new version is due. The first one after the app starts is due at once.
    push_nv  rsi
    frame_space 96
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 88], rax
    cmp      byte ptr [win_app_update_checked], 1
    jne      L_next
    mov      rdx, qword ptr [win_settings]
    cmp      byte ptr [rdx + 144], 1
    jne      L_next
    lea      rax, [rdx + 144]
    add      rdx, 116
    mov      rcx, qword ptr [rax + 16]
    lea      r8, [rsp + 32]
    mov      qword ptr [r8 + 16], rcx
    movups   xmm0, xmmword ptr [rax]
    movaps   xmmword ptr [r8], xmm0
    lea      rsi, [rsp + 64]
    mov      rcx, rsi
    call     coordinator_compute_next_run
    mov      rax, qword ptr [rsi + 8]
    jmp      L_branch
L_next:
    xor      eax, eax
L_branch:
    mov      rcx, qword ptr [rsp + 88]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 96
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 88]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
next_app_update_check ENDP

; show_control(HWND control, bool visible)
show_control PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      ebx, edx
    mov      rsi, rcx
    mov      edx, -16
    call     qword ptr [__imp_GetWindowLongW]
    shr      eax, 28
    and      eax, 1
    cmp      bl, al
    je       L_return
    movzx    edx, bl
    shl      edx, 3
    mov      rcx, rsi
    call     qword ptr [__imp_ShowWindow]
    nop
    add      rsp, 40
    pop      rbx
    pop      rsi
    jmp      request_layout
L_return:
    add      rsp, 40
    pop      rbx
    pop      rsi
    ret
show_control ENDP

; update_check_thread(LPVOID parameter) -> DWORD WINAPI
update_check_thread PROC PRIVATE FRAME
    push_nv  rsi
    frame_space 48
    .endprolog
    mov      rsi, rcx
    lea      rax, [rcx + 4528]
    lea      r9, [rcx + 8]
    mov      qword ptr [rsp + 32], rax
    mov      qword ptr [rsp + 40], 1024
    lea      r8, [s_app_version]
    xor      ecx, ecx
    xor      edx, edx
    call     self_update_check
    mov      dword ptr [rsi + 4], eax
    mov      rcx, qword ptr [win_window]
    mov      edx, WM_APP_UPDATE_CHECKED
    xor      r8d, r8d
    mov      r9, rsi
    call     qword ptr [__imp_PostMessageW]
    test     eax, eax
    jne      L_return
    mov      rcx, rsi
    call     xfree
L_return:
    xor      eax, eax
    add      rsp, 48
    pop      rsi
    ret
update_check_thread ENDP

; update_download_thread(LPVOID parameter) -> DWORD WINAPI
update_download_thread PROC PRIVATE FRAME
    push_nv  rsi
    frame_space 64
    .endprolog
    mov      rsi, rcx
    lea      rax, [rcx + 8618]
    add      rcx, 6570
    lea      r9, [rsi + 4522]
    lea      r8, [rsi + 2]
    mov      edx, 1024
    mov      qword ptr [rsp + 56], rdx
    mov      qword ptr [rsp + 48], rax
    mov      qword ptr [rsp + 40], rdx
    mov      qword ptr [rsp + 32], rcx
    xor      ecx, ecx
    xor      edx, edx
    call     self_update_download
    mov      byte ptr [rsi + 1], al
    mov      rcx, qword ptr [win_window]
    mov      edx, WM_APP_UPDATE_DOWNLOADED
    xor      r8d, r8d
    mov      r9, rsi
    call     qword ptr [__imp_PostMessageW]
    test     eax, eax
    jne      L_return
    mov      rcx, rsi
    call     xfree
L_return:
    xor      eax, eax
    add      rsp, 64
    pop      rsi
    ret
update_download_thread ENDP

; read_timing(const TimingControls *controls) -> ScheduleTiming
read_timing PROC PRIVATE FRAME
    ; What the controls say. Anything left unchosen keeps its saved value.
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      rdi, rdx
    mov      rsi, rcx
    mov      rax, qword ptr [rdx]
    mov      rcx, qword ptr [rax + 16]
    mov      qword ptr [rsi + 16], rcx
    movups   xmm0, xmmword ptr [rax]
    movups   xmmword ptr [rsi], xmm0
    mov      rcx, qword ptr [rdx + 72]
    mov      r15, qword ptr [__imp_SendMessageW]
    mov      edx, 327
    xor      r8d, r8d
    xor      r9d, r9d
    call     r15
    mov      rbx, rax
    mov      rcx, qword ptr [rdi + 80]
    mov      edx, 327
    xor      r8d, r8d
    xor      r9d, r9d
    call     r15
    mov      r14, rax
    mov      rcx, rdi
    call     selected_days
    mov      ebp, eax
    mov      rcx, qword ptr [rdi + 16]
    mov      edx, 327
    xor      r8d, r8d
    xor      r9d, r9d
    call     r15
    xor      ecx, ecx
    cmp      rax, 1
    sete     cl
    mov      dword ptr [rsi], ecx
    mov      rcx, rdi
    call     read_interval
    mov      dword ptr [rsi + 4], eax
    mov      rcx, qword ptr [rdi + 56]
    mov      edx, 327
    xor      r8d, r8d
    xor      r9d, r9d
    call     r15
    cmp      eax, 3
    jb       L_set_timing_interval_unit
    mov      rax, qword ptr [rdi]
    mov      eax, dword ptr [rax + 8]
L_set_timing_interval_unit:
    mov      dword ptr [rsi + 8], eax
    test     ebx, ebx
    js       L_test_minute_0
    mov      dword ptr [rsi + 12], ebx
L_test_minute_0:
    test     r14d, r14d
    js       L_test_days
    mov      dword ptr [rsi + 16], r14d
L_test_days:
    test     ebp, ebp
    je       L_return
    mov      dword ptr [rsi + 20], ebp
L_return:
    mov      rax, rsi
    add      rsp, 40
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
read_timing ENDP

; evaluate_app_update(void)
evaluate_app_update PROC PRIVATE FRAME
    ; Called by the 30-second timer. Checks once per app start and then at the chosen times, and installs when
    ; allowed.
    push_nv  rsi
    frame_space 32
    .endprolog
    cmp      byte ptr [win_app_update_busy], 0
    jne      L_return
    cmp      byte ptr [win_exiting], 0
    jne      L_return
    mov      rax, qword ptr [win_store]
    cmp      word ptr [rax + 2048], 0
    jne      L_return
    call     self_update_is_installed_copy
    test     al, al
    je       L_return
    mov      rax, qword ptr [win_settings]
    cmp      byte ptr [rax + 112], 1
    jne      L_return
    call     time_now
    cmp      rax, qword ptr [win_next_app_update_attempt]
    jge      L_test_w_has_app_update
L_return:
    add      rsp, 32
    pop      rsi
    ret
L_test_w_has_app_update:
    cmp      byte ptr [win_has_app_update], 0
    je       L_do_time_now
    add      rsp, 32
    pop      rsi
    jmp      maybe_install_app_update
L_do_time_now:
    call     time_now
    mov      rsi, rax
    call     next_app_update_check
    cmp      rsi, rax
    jl       L_return
    mov      cl, 1
    add      rsp, 32
    pop      rsi
    jmp      check_app_update
evaluate_app_update ENDP

; maybe_install_app_update(void)
maybe_install_app_update PROC PRIVATE FRAME
    frame_space 40
    .endprolog
    cmp      byte ptr [win_has_app_update], 1
    jne      L_return
    mov      rcx, qword ptr [win_settings]
    mov      dl, 1
    call     self_update_may_install
    test     al, al
    je       L_return
    mov      rcx, qword ptr [win_coordinator]
    call     coordinator_is_busy
    test     al, al
    jne      L_return
    cmp      byte ptr [win_retrieving_keys], 0
    jne      L_return
    cmp      byte ptr [win_dialog_open], 0
    jne      L_return
    call     time_now
    cmp      rax, qword ptr [win_next_app_update_attempt]
    jge      L_branch
L_return:
    add      rsp, 40
    ret
L_branch:
    mov      cl, 1
    add      rsp, 40
    jmp      install_app_update
maybe_install_app_update ENDP

; cancel_app_install(const wchar_t *file) -> bool
cancel_app_install PROC PRIVATE FRAME
    push_nv  rsi
    frame_space 32
    .endprolog
    mov      rsi, rcx
    cmp      byte ptr [win_install_canceled], 0
    jne      L_do_DeleteFileW
    mov      dl, byte ptr [win_install_automatic]
    mov      rcx, qword ptr [win_settings]
    call     self_update_may_install
    test     al, al
    je       L_do_DeleteFileW
    xor      eax, eax
    jmp      L_return
L_do_DeleteFileW:
    cmp      word ptr [rsi], 0
    je       L_do_set_text
    mov      rcx, rsi
    call     qword ptr [__imp_DeleteFileW]
L_do_set_text:
    mov      byte ptr [win_app_update_busy], 0
    mov      rcx, qword ptr [win_app_update_status]
    lea      rdx, [s_automatic_installation_canceled_the_update_is_s]
    call     set_text
    lea      rcx, [s_update_canceled]
    lea      rdx, [s_automatic_installation_was_turned_off_no_setup]
    xor      r8d, r8d
    call     show_summary
    call     refresh_app_update_controls
    mov      al, 1
L_return:
    add      rsp, 32
    pop      rsi
    ret
cancel_app_install ENDP

; app_update_failed(const wchar_t *reason, bool automatic)
app_update_failed PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 2432
    .endprolog
    mov      ebx, edx
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2424], rax
    call     time_now
    mov      rcx, 861C46800h
    add      rcx, rax
    mov      qword ptr [win_next_app_update_attempt], rcx
    lea      rax, [s_it_will_try_again_in_an_hour]
    lea      rcx, [s_empty]
    test     bl, bl
    cmovne   rcx, rax
    mov      qword ptr [rsp + 40], rcx
    mov      qword ptr [rsp + 32], rsi
    lea      r8, [s_version_s_could_not_be_installed_s_s]
    lea      rdi, [win_app_update]
    lea      rbx, [rsp + 56]
    mov      edx, 1184
    mov      rcx, rbx
    mov      r9, rdi
    call     str_fmt
    mov      rcx, qword ptr [win_app_update_status]
    mov      rdx, rbx
    call     set_text
    mov      qword ptr [rsp + 32], rsi
    lea      r8, [s_version_s_could_not_be_installed_s]
    mov      edx, 1184
    mov      rcx, rbx
    mov      r9, rdi
    call     str_fmt
    mov      rcx, rbx
    mov      dl, 1
    call     log_app_activity
    lea      rcx, [s_media_center_updater_could_not_update_itself]
    mov      rdx, rsi
    mov      r8d, 2
    call     show_summary
    mov      byte ptr [win_app_update_busy], 0
    call     refresh_app_update_controls
    mov      rax, qword ptr [rsp + 2424]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 2432
    pop      rbx
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2424]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
app_update_failed ENDP

; log_app_activity(const wchar_t *message, bool error)
log_app_activity PROC PRIVATE FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 72
    .endprolog
    mov      ebx, edx
    mov      rdi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 64], rax
    mov      ecx, ACTIVITY_BYTES
    call     xalloc
    mov      rsi, rax
    lea      r14, [rsp + 40]
    mov      rcx, r14
    call     dto_now
    mov      rax, qword ptr [r14 + 16]
    mov      qword ptr [rsi + 16], rax
    movups   xmm0, xmmword ptr [r14]
    movups   xmmword ptr [rsi], xmm0
    lea      rcx, [rsi + 24]
    lea      r8, [s_media_center_updater]
    mov      edx, 64
    call     str_copy
    lea      rcx, [rsi + 152]
    mov      edx, 1024
    mov      r8, rdi
    call     str_copy
    mov      byte ptr [rsi + ACTIVITY_ERROR], bl
    mov      rcx, qword ptr [win_store]
    mov      rdx, rsi
    call     store_log
    mov      rcx, rsi
    call     add_activity
    mov      rcx, rsi
    call     xfree
    mov      rax, qword ptr [rsp + 64]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 72
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 64]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
log_app_activity ENDP

; refresh_row(ProgramRow *row)
refresh_row PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 536
    .endprolog
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 528], rax
    lea      rax, [rcx + 208]
    lea      r9, [rcx + 16]
    mov      qword ptr [rsp + 32], rax
    lea      r8, [s_installed_s_latest_s]
    lea      rdi, [rsp + 48]
    mov      edx, 240
    mov      rcx, rdi
    call     str_fmt
    mov      rcx, rsi
    call     state_label
    mov      rcx, qword ptr [rsi + 2464]
    mov      rdx, rax
    call     set_text
    mov      rcx, qword ptr [rsi + 2472]
    mov      rdx, rdi
    call     set_text
    lea      rdx, [rsi + 400]
    mov      rcx, qword ptr [rsi + 2480]
    call     set_text
    mov      rcx, qword ptr [rsp + 528]
    xor      rcx, rsp
    call     check_stack_cookie
    mov      rcx, rsi
    add      rsp, 536
    pop      rdi
    pop      rsi
    jmp      enable_row
refresh_row ENDP

; Enabling controls does not change the version, status or message labels.
enable_row PROC PRIVATE FRAME
    push_nv  rsi
    frame_space 32
    .endprolog
    mov      rsi, rcx
    mov      dl, byte ptr [rsi + 8]
    mov      rcx, qword ptr [rsi + 2496]
    call     enable_control
    call     app_is_development
    test     al, al
    jne      L_next
    mov      rax, qword ptr [rsi]
    cmp      byte ptr [rax + 4], 1
    jne      L_next
    mov      dl, byte ptr [rsi + 8]
    jmp      L_do_enable_control
L_next:
    xor      edx, edx
L_do_enable_control:
    mov      rcx, qword ptr [rsi + 2512]
    call     enable_control
    mov      dl, byte ptr [rsi + 8]
    mov      rcx, qword ptr [rsi + 2520]
    add      rsp, 32
    pop      rsi
    jmp      enable_control
enable_row ENDP

; state_label(const ProgramRow *row) -> const wchar_t *
state_label PROC PRIVATE
    mov      rax, qword ptr [rcx]
    cmp      byte ptr [rax + 4], 1
    jne      L_return
    mov      eax, dword ptr [rcx + 12]
    dec      eax
    cmp      eax, 8
    ja       L_return_2
    mov      eax, eax
    lea      rcx, [table_state_label]
    mov      rax, qword ptr [rcx + 8*rax]
    ret
L_return:
    lea      rax, [s_monitoring_off]
    ret
L_return_2:
    lea      rax, [s_not_checked]
    ret
state_label ENDP

; bind_activity(ActivityRow *row, const ActivityEntry *entry)
bind_activity PROC PRIVATE FRAME
    ; Reuse the existing label style. Empty rows need no child windows.
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 216
    .endprolog
    mov      rdi, rdx
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 208], rax
    mov      rcx, qword ptr [rdx + 8]
    lea      rax, [rsp + 48]
    mov      qword ptr [rsp + 32], rax
    mov      qword ptr [rsp + 40], 80
    lea      rdx, [s_mmm_d]
    lea      r8, [s_punctuation]
    lea      r9, [s_h_mm_tt]
    call     time_format_local
    mov      rcx, qword ptr [rsi]
    test     rcx, rcx
    je       L_do_ui_label
    lea      rdx, [rsp + 48]
    call     ui_set_text
    lea      rdx, [rdi + 24]
    mov      rcx, qword ptr [rsi + 8]
    call     ui_set_text
    add      rdi, 152
    mov      rcx, qword ptr [rsi + 16]
    mov      rdx, rdi
    call     ui_set_text
    jmp      L_branch
L_do_ui_label:
    mov      rbx, qword ptr [win_panels]
    mov      ebp, 1
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [rsp + 48]
    mov      rcx, rbx
    mov      r8d, 2
    mov      r9d, 1
    call     ui_label
    mov      qword ptr [rsi], rax
    lea      rdx, [rdi + 24]
    mov      dword ptr [rsp + 32], ebp
    mov      rcx, rbx
    mov      r8d, 3
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [rsi + 8], rax
    add      rdi, 152
    mov      dword ptr [rsp + 32], ebp
    mov      rcx, rbx
    mov      rdx, rdi
    mov      r8d, 2
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [rsi + 16], rax
L_branch:
    mov      rax, qword ptr [rsp + 208]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 216
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 208]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
bind_activity ENDP

; apply_discovered_key(ApplicationId id, const KeyDiscovery *result, HWND address_box, HWND key_box, HWND
; status, const wchar_t *original_address, const wchar_t *original_key) -> bool
apply_discovered_key PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 8600
    .endprolog
    mov      r15, r9
    mov      r13, r8
    mov      rsi, rdx
    mov      edi, ecx
    mov      rbx, qword ptr [rsp + 8712]
    mov      r14, qword ptr [rsp + 8704]
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 8592], rax
    call     app_name
    mov      r12, rax
    lea      rbp, [rsp + 4424]
    mov      rcx, r13
    mov      rdx, rbp
    mov      r8d, URL_CHARS
    mov      r9b, 1
    call     get_text
    lea      rdx, [rsp + 2224]
    mov      rcx, r15
    mov      r8d, KEY_CHARS
    xor      r9d, r9d
    call     get_text
    mov      rcx, rbp
    mov      rdx, rbx
    call     wide_compare
    test     eax, eax
    jne      L_next
    mov      rdx, qword ptr [rsp + 8720]
    lea      rcx, [rsp + 2224]
    call     wide_compare
    test     eax, eax
    je       L_do_str_fmt_2
L_next:
    lea      r8, [s_s_your_latest_changes_were_kept_choose_find_api]
L_do_str_fmt:
    lea      rsi, [rsp + 48]
    mov      edx, 1088
    mov      rcx, rsi
    mov      r9, r12
    call     str_fmt
    mov      rcx, r14
    mov      rdx, rsi
    call     set_text
L_next_2:
    xor      eax, eax
L_branch:
    mov      rcx, qword ptr [rsp + 8592]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 8600
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_do_str_fmt_2:
    test     rsi, rsi
    je       L_branch_2
    lea      rax, [rsi + 2202]
    mov      qword ptr [rsp + 32], rax
    lea      r8, [s_s_s]
    lea      r13, [rsp + 48]
    mov      edx, 1088
    mov      rcx, r13
    mov      r9, r12
    call     str_fmt
    mov      rcx, r14
    mov      rdx, r13
    call     set_text
    cmp      byte ptr [rsi], 1
    jne      L_next_2
    add      rsi, 2
    mov      rcx, r15
    mov      rdx, rsi
    call     qword ptr [__imp_SetWindowTextW]
    mov      rcx, qword ptr [win_settings]
    mov      edx, edi
    call     settings_program
    lea      rcx, [rax + 6]
    mov      edx, URL_CHARS
    mov      r8, rbx
    call     str_copy
    mov      rcx, qword ptr [win_settings]
    mov      edx, edi
    call     settings_program
    lea      rcx, [rax + PROGRAM_KEY]
    mov      edx, KEY_CHARS
    mov      r8, rsi
    call     str_copy
    mov      al, 1
    jmp      L_branch
L_branch_2:
    lea      r8, [s_s_a_saved_key_is_already_filled_in_find_api_key]
    jmp      L_do_str_fmt
L_cookie_error:
    mov      rcx, qword ptr [rsp + 8592]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
apply_discovered_key ENDP

; apply_pulsarr_key(const KeyDiscovery *result, const wchar_t *original_key) -> bool
apply_pulsarr_key PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 2240
    .endprolog
    mov      rdi, rdx
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2232], rax
    mov      rcx, qword ptr [win_pulsarr_key]
    lea      rbx, [rsp + 32]
    mov      rdx, rbx
    mov      r8d, KEY_CHARS
    xor      r9d, r9d
    call     get_text
    mov      rcx, rbx
    mov      rdx, rdi
    call     wide_compare
    test     eax, eax
    je       L_do_set_text
    mov      rcx, qword ptr [win_pulsarr_key_status]
    lea      rdx, [s_your_latest_change_was_kept_choose_find_key_aga]
    call     set_text
    jmp      L_next
L_do_set_text:
    lea      rdx, [rsi + 2202]
    mov      rcx, qword ptr [win_pulsarr_key_status]
    call     set_text
    cmp      byte ptr [rsi], 1
    jne      L_next
    ; Set the saved key first so the box's change notification sees nothing new to save.
    add      rsi, 2
    mov      rcx, qword ptr [win_settings]
    mov      edx, 4
    call     settings_program
    lea      rcx, [rax + PROGRAM_KEY]
    mov      edx, KEY_CHARS
    mov      r8, rsi
    call     str_copy
    mov      rcx, qword ptr [win_pulsarr_key]
    mov      rdx, rsi
    call     qword ptr [__imp_SetWindowTextW]
    mov      al, 1
    jmp      L_branch
L_next:
    xor      eax, eax
L_branch:
    mov      rcx, qword ptr [rsp + 2232]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 2240
    pop      rbx
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2232]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
apply_pulsarr_key ENDP

; info_set(InfoBar *bar, const wchar_t *title, const wchar_t *message, Severity severity)
info_set PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      ebp, r9d
    mov      rsi, r8
    mov      rbx, rdx
    mov      rdi, rcx
    mov      dword ptr [rcx + 24], r9d
    add      ebp, 2
    mov      rcx, qword ptr [rcx]
    mov      edx, ebp
    call     ui_set_surface
    mov      rcx, qword ptr [rdi + 8]
    mov      edx, ebp
    call     ui_set_surface
    mov      rcx, qword ptr [rdi + 16]
    test     rcx, rcx
    je       L_do_set_text
    mov      edx, ebp
    call     ui_set_surface
L_do_set_text:
    mov      rcx, qword ptr [rdi]
    mov      rdx, rbx
    call     set_text
    mov      rcx, qword ptr [rdi + 8]
    mov      rdx, rsi
    add      rsp, 40
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    jmp      set_text
info_set ENDP

; refresh_pulsarr_key_panel(void)
refresh_pulsarr_key_panel PROC PRIVATE FRAME
    ; The key is only used to ask Pulsarr whether it is busy before an automatic install. A saved key keeps the
    ; panel visible so it can be changed or cleared.
    push_nv  rsi
    frame_space 32
    .endprolog
    mov      rcx, qword ptr [win_settings]
    mov      edx, 4
    call     settings_program
    cmp      byte ptr [rax + 4], 1
    jne      L_next
    cmp      byte ptr [rax + 5], 1
    jne      L_next
    cmp      byte ptr [rax + PROGRAM_WAIT], 1
    jne      L_next
    mov      sil, 1
    cmp      byte ptr [win_pulsarr_needs_key], 0
    jne      L_do_show_control
    cmp      word ptr [rax + PROGRAM_KEY], 0
    setne    sil
    jmp      L_do_show_control
L_next:
    xor      esi, esi
L_do_show_control:
    mov      rcx, qword ptr [win_pulsarr_key_title]
    mov      edx, esi
    call     show_control
    mov      rcx, qword ptr [win_pulsarr_key_description]
    mov      edx, esi
    call     show_control
    mov      rcx, qword ptr [win_pulsarr_key]
    mov      edx, esi
    call     show_control
    mov      rcx, qword ptr [win_pulsarr_key_show]
    mov      edx, esi
    call     show_control
    mov      rcx, qword ptr [win_find_pulsarr_key]
    mov      edx, esi
    call     show_control
    mov      rcx, qword ptr [win_pulsarr_key_status]
    mov      edx, esi
    add      rsp, 32
    pop      rsi
    jmp      show_control
refresh_pulsarr_key_panel ENDP

; paint_panel(Panel *panel)
paint_panel PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 248
    .endprolog
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 240], rax
    call     ui_theme
    mov      rdi, rax
    mov      rcx, qword ptr [rsi]
    lea      r14, [rsp + 168]
    mov      rdx, r14
    call     qword ptr [__imp_BeginPaint]
    mov      r12, rax
    mov      r15d, dword ptr [r14 + 20]
    sub      r15d, dword ptr [r14 + 12]
    mov      ebp, dword ptr [r14 + 24]
    sub      ebp, dword ptr [r14 + 16]
    test     r15d, r15d
    setle    al
    test     ebp, ebp
    setle    cl
    or       cl, al
    jne      L_do_EndPaint
    mov      qword ptr [rsp + 88], rdi
    lea      r13, [rsp + 180]
    mov      rcx, r12
    call     qword ptr [__imp_CreateCompatibleDC]
    mov      rdi, rax
    mov      rcx, r12
    mov      edx, r15d
    mov      r8d, ebp
    call     qword ptr [__imp_CreateCompatibleBitmap]
    mov      rcx, rdi
    mov      qword ptr [rsp + 136], rax
    mov      rdx, rax
    call     qword ptr [__imp_SelectObject]
    mov      qword ptr [rsp + 128], rax
    xor      r8d, r8d
    sub      r8d, dword ptr [r13 + 4]
    xor      edx, edx
    sub      edx, dword ptr [r13]
    mov      rcx, rdi
    xor      r9d, r9d
    call     qword ptr [__imp_SetViewportOrgEx]
    xor      ecx, ecx
    call     ui_surface_brush
    mov      qword ptr [rsp + 80], rdi
    mov      rcx, rdi
    mov      rdx, r13
    mov      r8, rax
    call     qword ptr [__imp_FillRect]
    cmp      dword ptr [rsi + 10264], 0
    jle      L_do_SetViewportOrgEx
    mov      rax, qword ptr [rsp + 88]
    add      rax, 60
    mov      qword ptr [rsp + 120], rax
    lea      rbx, [rsi + 48]
    lea      r13, [rsp + 144]
    mov      r14, qword ptr [__imp_OffsetRect]
    xor      edi, edi
    mov      qword ptr [rsp + 96], r12
L_branch:
    movups   xmm0, xmmword ptr [rbx - 20]
    movaps   xmmword ptr [rsp + 144], xmm0
    xor      r8d, r8d
    sub      r8d, dword ptr [rsi + 8]
    mov      rcx, r13
    xor      edx, edx
    call     r14
    mov      eax, dword ptr [rsp + 156]
    cmp      eax, dword ptr [rsp + 184]
    jl       L_loop_int_i_0_i_panel_decor_co
    mov      r8d, dword ptr [rsp + 148]
    cmp      r8d, dword ptr [rsp + 192]
    jg       L_loop_int_i_0_i_panel_decor_co
    mov      r9d, dword ptr [rsp + 152]
    cmp      r9d, dword ptr [rsp + 180]
    jl       L_loop_int_i_0_i_panel_decor_co
    mov      edx, dword ptr [rsp + 144]
    cmp      edx, dword ptr [rsp + 188]
    jle      L_branch_2
L_loop_int_i_0_i_panel_decor_co:
    inc      rdi
    movsxd   rax, dword ptr [rsi + 10264]
    add      rbx, 32
    cmp      rdi, rax
    jl       L_branch
    jmp      L_do_SetViewportOrgEx
L_branch_2:
    mov      eax, dword ptr [rbx - 24]
    cmp      rax, 3
    ja       L_loop_int_i_0_i_panel_decor_co
    lea      rcx, [paint_panel_dispatch]
    movsxd   rax, dword ptr [rcx + 4*rax]
    add      rax, rcx
    jmp      rax
L_do_ui_px:
    mov      rax, qword ptr [rsp + 88]
    mov      ecx, dword ptr [rax + 8]
    mov      dword ptr [rsp + 76], ecx
    mov      r12d, r15d
    mov      r15d, dword ptr [rax + 44]
    mov      ecx, 8
    call     ui_px
    mov      dword ptr [rsp + 32], r15d
    mov      r15d, r12d
    mov      r12, qword ptr [rsp + 96]
    mov      byte ptr [rsp + 40], 1
    mov      rcx, qword ptr [rsp + 80]
    mov      rdx, r13
    mov      r8d, eax
    mov      r9d, dword ptr [rsp + 76]
    call     ui_round_rect
    jmp      L_loop_int_i_0_i_panel_decor_co
L_do_ui_circle:
    mov      eax, dword ptr [rbx - 4]
    sub      r9d, edx
    mov      dword ptr [rsp + 32], eax
    mov      rcx, qword ptr [rsp + 80]
    call     ui_circle
    jmp      L_loop_int_i_0_i_panel_decor_co
L_do_GetFocus:
    mov      dword ptr [rsp + 76], r15d
    call     qword ptr [__imp_GetFocus]
    mov      rcx, qword ptr [rbx]
    mov      rdx, qword ptr [rsp + 120]
    cmp      rax, rcx
    mov      r15, qword ptr [rsp + 88]
    je       L_do_ui_px_2
    call     qword ptr [__imp_IsWindowEnabled]
    xor      ecx, ecx
    test     eax, eax
    setne    cl
    lea      rdx, [r15 + 8*rcx]
    add      rdx, 84
L_do_ui_px_2:
    mov      r12d, dword ptr [rdx]
    mov      r15d, dword ptr [r15 + 88]
    mov      ecx, 4
    call     ui_px
    mov      dword ptr [rsp + 32], r12d
    mov      byte ptr [rsp + 40], 1
    mov      rcx, qword ptr [rsp + 80]
    mov      rdx, r13
    mov      r8d, eax
    mov      r9d, r15d
    call     ui_round_rect
    mov      r15d, dword ptr [rsp + 76]
    mov      r12, qword ptr [rsp + 96]
    jmp      L_loop_int_i_0_i_panel_decor_co
L_do_ui_px_3:
    mov      dword ptr [rsp + 76], r15d
    mov      rcx, qword ptr [rsp + 88]
    mov      r15d, dword ptr [rcx + 44]
    mov      eax, dword ptr [rbx - 4]
    add      eax, 2
    cdqe
    mov      r12d, dword ptr [rcx + 4*rax + 4]
    mov      ecx, 6
    call     ui_px
    mov      dword ptr [rsp + 32], r15d
    mov      byte ptr [rsp + 40], 1
    mov      rcx, qword ptr [rsp + 80]
    mov      rdx, r13
    mov      r8d, eax
    mov      r9d, r12d
    call     ui_round_rect
    mov      eax, dword ptr [rbx - 4]
    mov      dword ptr [rsp + 116], eax
    mov      ecx, 18
    call     ui_px
    mov      dword ptr [rsp + 112], eax
    mov      r15d, dword ptr [rsp + 148]
    mov      ecx, 13
    call     ui_px
    add      r15d, eax
    mov      dword ptr [rsp + 108], r15d
    mov      ecx, 1
    call     ui_line_height
    mov      r15d, eax
    mov      ecx, 18
    call     ui_px
    sub      r15d, eax
    mov      r12d, r15d
    shr      r12d, 31
    add      r12d, r15d
    sar      r12d, 1
    add      r12d, dword ptr [rsp + 108]
    mov      r15d, dword ptr [rsp + 144]
    mov      ecx, 16
    call     ui_px
    add      r15d, eax
    mov      eax, dword ptr [rsp + 116]
    mov      dword ptr [rsp + 32], eax
    mov      rcx, qword ptr [rsp + 80]
    mov      edx, r15d
    mov      r15d, dword ptr [rsp + 76]
    mov      r8d, r12d
    mov      r12, qword ptr [rsp + 96]
    mov      r9d, dword ptr [rsp + 112]
    call     ui_severity_icon
    jmp      L_loop_int_i_0_i_panel_decor_co
L_do_SetViewportOrgEx:
    mov      rdi, qword ptr [rsp + 80]
    mov      rcx, rdi
    xor      edx, edx
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_SetViewportOrgEx]
    mov      edx, dword ptr [rsp + 180]
    mov      r8d, dword ptr [rsp + 184]
    xor      eax, eax
    mov      dword ptr [rsp + 56], eax
    mov      dword ptr [rsp + 48], eax
    mov      qword ptr [rsp + 40], rdi
    mov      dword ptr [rsp + 32], ebp
    mov      dword ptr [rsp + 64], 13369376
    mov      rcx, r12
    mov      r9d, r15d
    call     qword ptr [__imp_BitBlt]
    mov      rcx, rdi
    mov      rdx, qword ptr [rsp + 128]
    call     qword ptr [__imp_SelectObject]
    mov      rcx, qword ptr [rsp + 136]
    call     qword ptr [__imp_DeleteObject]
    mov      rcx, rdi
    call     qword ptr [__imp_DeleteDC]
L_do_EndPaint:
    mov      rcx, qword ptr [rsi]
    lea      rdx, [rsp + 168]
    call     qword ptr [__imp_EndPaint]
    mov      rax, qword ptr [rsp + 240]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 248
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 240]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
    align 4
paint_panel_dispatch LABEL DWORD
    dd       L_do_ui_px-paint_panel_dispatch
    dd       L_do_ui_px_3-paint_panel_dispatch
    dd       L_do_ui_circle-paint_panel_dispatch
    dd       L_do_GetFocus-paint_panel_dispatch
paint_panel ENDP

; scroll_panel(Panel *panel, int position)
scroll_panel PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 96
    .endprolog
    mov      edi, edx
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 88], rax
    mov      rcx, qword ptr [rcx]
    lea      rbx, [rsp + 72]
    mov      rdx, rbx
    call     qword ptr [__imp_GetClientRect]
    mov      eax, dword ptr [rsi + 12]
    sub      eax, dword ptr [rbx + 12]
    xor      ecx, ecx
    test     eax, eax
    cmovle   eax, ecx
    mov      r8d, dword ptr [rsi + 8]
    cmp      edi, eax
    cmovl    eax, edi
    test     eax, eax
    cmovle   eax, ecx
    sub      r8d, eax
    je       L_branch
    mov      dword ptr [rsi + 8], eax
    mov      rcx, qword ptr [rsi]
    xorps    xmm0, xmm0
    movups   xmmword ptr [rsp + 32], xmm0
    mov      dword ptr [rsp + 56], 7
    mov      qword ptr [rsp + 48], 0
    xor      edx, edx
    xor      r9d, r9d
    call     qword ptr [__imp_ScrollWindowEx]
    mov      rcx, rsi
    call     update_scroll_bar
    mov      rcx, qword ptr [rsi]
    call     qword ptr [__imp_UpdateWindow]
L_branch:
    mov      rax, qword ptr [rsp + 88]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 96
    pop      rbx
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 88]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
scroll_panel ENDP

; create_info(InfoBar *bar, HWND parent, const wchar_t *title, const wchar_t *message)
create_info PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      rsi, r9
    mov      rdi, rdx
    mov      rbx, rcx
    mov      ebp, 2
    mov      dword ptr [rsp + 32], ebp
    mov      rcx, rdx
    mov      rdx, r8
    mov      r8d, 1
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [rbx], rax
    mov      dword ptr [rsp + 32], ebp
    mov      rcx, rdi
    mov      rdx, rsi
    xor      r8d, r8d
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [rbx + 8], rax
    mov      dword ptr [rbx + 24], 0
    mov      byte ptr [rbx + 28], 1
    add      rsp, 40
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    ret
create_info ENDP

; create_timing(TimingControls *controls, HWND parent, ScheduleTiming *timing, int first_id)
create_timing PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 136
    .endprolog
    mov      edi, r9d
    mov      r14, rdx
    mov      rbx, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 128], rax
    mov      qword ptr [rcx], r8
    mov      dword ptr [rsp + 32], 1
    lea      rdx, [s_when_to_check]
    xor      esi, esi
    mov      rcx, r14
    xor      r8d, r8d
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [rbx + 8], rax
    mov      qword ptr [rsp + 48], r14
    mov      rcx, r14
    mov      qword ptr [rsp + 56], rdi
    mov      edx, edi
    call     ui_combo
    mov      r14, rax
    mov      qword ptr [rbx + 16], rax
    lea      rdi, [create_timing_modes]
    mov      r13, qword ptr [__imp_SendMessageW]
L_loop_int_i_0_i_count_i:
    mov      r9, qword ptr [rsi + rdi]
    mov      rcx, r14
    mov      edx, 323
    xor      r8d, r8d
    call     r13
    add      rsi, 8
    cmp      rsi, 16
    jne      L_loop_int_i_0_i_count_i
    mov      ebp, 1
    mov      dword ptr [rsp + 32], ebp
    lea      rdx, [s_time_between_checks]
    xor      r15d, r15d
    mov      rsi, qword ptr [rsp + 48]
    mov      rcx, rsi
    xor      r8d, r8d
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [rbx + 24], rax
    mov      rdi, qword ptr [rsp + 56]
    lea      edx, [rdi + 1]
    mov      rcx, rsi
    xor      r8d, r8d
    xor      r9d, r9d
    call     ui_edit
    mov      qword ptr [rbx + 32], rax
    mov      rcx, rax
    mov      edx, -16
    call     qword ptr [__imp_GetWindowLongW]
    or       eax, 8192
    mov      rcx, qword ptr [rbx + 32]
    mov      edx, -16
    mov      r8d, eax
    call     qword ptr [__imp_SetWindowLongW]
    mov      rcx, qword ptr [rbx + 32]
    mov      r8d, 5
    mov      edx, 197
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    lea      edx, [rdi + 2]
    mov      dword ptr [rsp + 32], ebp
    lea      r8, [s_punctuation_2]
    mov      rcx, rsi
    xor      r9d, r9d
    call     ui_button
    mov      qword ptr [rbx + 40], rax
    lea      edx, [rdi + 3]
    mov      dword ptr [rsp + 32], ebp
    lea      r8, [s_punctuation_3]
    mov      rcx, rsi
    xor      r9d, r9d
    call     ui_button
    mov      qword ptr [rbx + 48], rax
    lea      edx, [rdi + 4]
    mov      rcx, rsi
    call     ui_combo
    mov      r14, rax
    mov      qword ptr [rbx + 56], rax
    lea      rsi, [create_timing_units]
L_loop_int_i_0_i_count_i_2:
    mov      r9, qword ptr [r15 + rsi]
    mov      rcx, r14
    mov      edx, 323
    xor      r8d, r8d
    call     r13
    add      r15, 8
    cmp      r15, 24
    jne      L_loop_int_i_0_i_count_i_2
    mov      dword ptr [rsp + 32], 1
    lea      rdx, [s_local_time]
    xor      r14d, r14d
    mov      rsi, qword ptr [rsp + 48]
    mov      rcx, rsi
    xor      r8d, r8d
    xor      r9d, r9d
    call     ui_label
    mov      qword ptr [rbx + 64], rax
    lea      edx, [rdi + 5]
    mov      rcx, rsi
    call     ui_combo
    mov      qword ptr [rbx + 72], rax
    lea      edx, [rdi + 6]
    mov      rcx, rsi
    call     ui_combo
    mov      qword ptr [rbx + 80], rax
    mov      dword ptr [rsp + 32], 1
    lea      rdx, [s_on_these_days]
    xor      r12d, r12d
    mov      rdi, qword ptr [rsp + 48]
    mov      rcx, rdi
    xor      r8d, r8d
    xor      r9d, r9d
    call     ui_label
    ; The days in the order and with the names of the user's region. Windows counts them from Monday.
    mov      qword ptr [rbx + 88], rax
    mov      rsi, qword ptr [rsp + 56]
    add      esi, 7
    lea      r14, [rsp + 64]
    mov      r13, qword ptr [__imp_GetLocaleInfoEx]
    lea      r15, [s_day_d]
L_next_2:
    mov      eax, dword ptr [win_first_day]
    add      eax, r12d
    cdqe
    imul     rbp, rax, -1840700269
    shr      rbp, 32
    add      ebp, eax
    mov      ecx, ebp
    shr      ecx, 31
    sar      ebp, 2
    add      ebp, ecx
    lea      ecx, [8*rbp]
    sub      ebp, ecx
    add      ebp, eax
    xor      eax, eax
    test     ebp, ebp
    setg     al
    neg      eax
    or       eax, 6
    lea      edx, [rax + rbp]
    add      edx, 49
    xor      ecx, ecx
    mov      r8, r14
    mov      r9d, 32
    call     r13
    test     eax, eax
    jne      L_do_ui_button
    lea      r9d, [rbp + 1]
    mov      edx, 32
    mov      rcx, r14
    mov      r8, r15
    call     str_fmt
L_do_ui_button:
    lea      edx, [rsi + rbp]
    mov      dword ptr [rsp + 32], 1
    mov      rcx, rdi
    mov      r8, r14
    mov      r9d, 3
    call     ui_button
    movsxd   rcx, ebp
    mov      qword ptr [rbx + 8*rcx + 96], rax
    inc      r12d
    cmp      r12d, 7
    jne      L_next_2
    mov      rax, qword ptr [rsp + 128]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 136
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 128]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
create_timing ENDP

; load_timing(const TimingControls *controls)
load_timing PROC PRIVATE FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      rsi, rcx
    mov      rdi, qword ptr [rcx]
    mov      rcx, qword ptr [rcx + 16]
    xor      r8d, r8d
    cmp      dword ptr [rdi], 1
    sete     r8b
    mov      rbx, qword ptr [__imp_SendMessageW]
    xor      r14d, r14d
    mov      edx, 334
    xor      r9d, r9d
    call     rbx
    movsxd   r8, dword ptr [rdi + 8]
    mov      rcx, qword ptr [rsi + 56]
    mov      edx, 334
    xor      r9d, r9d
    call     rbx
    mov      rcx, rsi
    call     show_interval
L_loop_int_i_0_i_7_i:
    mov      eax, dword ptr [rdi + 20]
    mov      rcx, qword ptr [rsi + 8*r14 + 96]
    xor      r8d, r8d
    bt       eax, r14d
    setb     r8b
    mov      edx, 241
    xor      r9d, r9d
    call     rbx
    inc      r14
    cmp      r14, 7
    jne      L_loop_int_i_0_i_7_i
    add      rsp, 40
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
load_timing ENDP

; info_open(InfoBar *bar, bool open)
info_open PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      ebx, edx
    mov      rsi, rcx
    mov      byte ptr [rcx + 28], dl
    mov      rcx, qword ptr [rcx]
    call     show_control
    mov      rcx, qword ptr [rsi + 8]
    mov      edx, ebx
    call     show_control
    mov      rcx, qword ptr [rsi + 16]
    test     rcx, rcx
    je       L_branch
    mov      edx, ebx
    call     show_control
    nop
L_branch:
    add      rsp, 40
    pop      rbx
    pop      rsi
    jmp      request_layout
info_open ENDP

; post_copy(UINT message, WPARAM wparam, const void *data, size_t size)
post_copy PROC PRIVATE FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      rdi, r9
    mov      rbx, r8
    mov      r14, rdx
    mov      ebp, ecx
    mov      rcx, r9
    call     xalloc
    mov      rsi, rax
    mov      rcx, rax
    mov      rdx, rbx
    mov      r8, rdi
    call     copy_bytes
    mov      rcx, qword ptr [win_window]
    mov      edx, ebp
    mov      r8, r14
    mov      r9, rsi
    call     qword ptr [__imp_PostMessageW]
    test     eax, eax
    je       L_test_postmessagew_w_window_me
    add      rsp, 32
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_test_postmessagew_w_window_me:
    mov      rcx, rsi
    add      rsp, 32
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    jmp      xfree
post_copy ENDP

; show_timing_mode(const TimingControls *controls)
show_timing_mode PROC PRIVATE FRAME
    ; Shows the interval boxes, or the time and days, whichever the chosen way of timing uses.
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      rsi, rcx
    mov      rcx, qword ptr [rcx + 16]
    xor      r14d, r14d
    mov      edx, 327
    xor      r8d, r8d
    xor      r9d, r9d
    call     qword ptr [__imp_SendMessageW]
    mov      rdi, rax
    cmp      rax, 1
    sete     bl
    setne    bpl
    jne      show_mode
    ; Only a daily schedule needs the 24 hour and 60 minute choices.
    ; Until then CB_GETCURSEL returns CB_ERR and read_timing keeps the saved time.
    mov      rax, qword ptr [rsi]
    mov      rcx, qword ptr [rsi + 72]
    mov      edx, 24
    mov      r8d, dword ptr [rax + TIMING_HOUR]
    call     fill_time_choices
    mov      rax, qword ptr [rsi]
    mov      rcx, qword ptr [rsi + 80]
    mov      edx, 60
    mov      r8d, dword ptr [rax + TIMING_MINUTE]
    call     fill_time_choices
show_mode:
    mov      rcx, qword ptr [rsi + 24]
    mov      edx, ebp
    call     show_control
    mov      rcx, qword ptr [rsi + 32]
    mov      edx, ebp
    call     show_control
    mov      rcx, qword ptr [rsi + 40]
    mov      edx, ebp
    call     show_control
    mov      rcx, qword ptr [rsi + 48]
    mov      edx, ebp
    call     show_control
    mov      rcx, qword ptr [rsi + 56]
    mov      edx, ebp
    call     show_control
    mov      rcx, qword ptr [rsi + 64]
    mov      edx, ebx
    call     show_control
    mov      rcx, qword ptr [rsi + 72]
    mov      edx, ebx
    call     show_control
    mov      rcx, qword ptr [rsi + 80]
    mov      edx, ebx
    call     show_control
    mov      rcx, qword ptr [rsi + 88]
    mov      edx, ebx
    call     show_control
L_do_show_control:
    cmp      rdi, 1
    sete     dl
    mov      rcx, qword ptr [rsi + 8*r14 + 96]
    call     show_control
    inc      r14
    cmp      r14, 7
    jne      L_do_show_control
    add      rsp, 32
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    ret
show_timing_mode ENDP

; layout_window(void)
layout_window PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 136
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 128], rax
    mov      rcx, qword ptr [win_window]
    lea      rdx, [rsp + 112]
    call     qword ptr [__imp_GetClientRect]
    mov      ecx, 32
    call     ui_px
    mov      esi, eax
    mov      qword ptr [rsp + 72], rsi
    mov      ecx, 52
    call     ui_px
    mov      r13d, eax
    mov      ecx, 28
    call     ui_px
    mov      ebx, eax
    mov      dword ptr [rsp + 68], eax
    mov      ecx, 6
    call     ui_line_height
    mov      r12d, eax
    mov      qword ptr [rsp + 96], r12
    xor      r15d, r15d
    xor      ecx, ecx
    call     ui_line_height
    mov      r14d, eax
    mov      qword ptr [rsp + 104], r14
    add      esi, r13d
    mov      ecx, 16
    call     ui_px
    add      esi, eax
    mov      dword ptr [rsp + 84], esi
    mov      ecx, 3
    call     ui_px
    add      eax, r12d
    add      eax, r14d
    mov      ecx, r13d
    mov      qword ptr [rsp + 88], r13
    sub      ecx, eax
    mov      r12d, ecx
    shr      r12d, 31
    add      r12d, ecx
    sar      r12d, 1
    add      r12d, ebx
    mov      rcx, qword ptr [win_install]
    call     ui_text_size
    mov      rsi, rax
    mov      ecx, 24
    call     ui_px
    mov      edi, eax
    add      edi, esi
    mov      rcx, qword ptr [win_check]
    call     ui_text_size
    mov      rsi, rax
    mov      ecx, 24
    call     ui_px
    mov      r14d, eax
    add      r14d, esi
    mov      ecx, 32
    call     ui_px
    mov      ebp, eax
    mov      eax, r13d
    sub      eax, ebp
    mov      ebx, eax
    shr      ebx, 31
    add      ebx, eax
    sar      ebx, 1
    add      ebx, dword ptr [rsp + 68]
    lea      rax, [rsp + 112]
    mov      r13d, dword ptr [rax + 8]
    mov      rax, qword ptr [rsp + 72]
    add      eax, edi
    sub      r13d, eax
    mov      rdx, qword ptr [win_install]
    mov      dword ptr [rsp + 40], ebp
    mov      dword ptr [rsp + 32], edi
    xor      ecx, ecx
    mov      r8d, r13d
    mov      r9d, ebx
    call     place
    mov      ecx, 10
    call     ui_px
    add      eax, r14d
    mov      r8d, r13d
    sub      r8d, eax
    mov      rdx, qword ptr [win_check]
    mov      dword ptr [rsp + 40], ebp
    mov      dword ptr [rsp + 32], r14d
    xor      ecx, ecx
    mov      r9d, ebx
    call     place
    mov      ecx, 22
    call     ui_px
    mov      dword ptr [rsp + 80], eax
    mov      ecx, 22
    call     ui_px
    mov      edi, eax
    mov      ecx, 22
    call     ui_px
    sub      ebp, eax
    mov      esi, ebp
    shr      esi, 31
    add      esi, ebp
    sar      esi, 1
    add      esi, ebx
    mov      ecx, 10
    call     ui_px
    mov      ebx, eax
    mov      ecx, 10
    call     ui_px
    mov      ebp, eax
    mov      ecx, 22
    call     ui_px
    add      ebp, ebx
    add      ebp, eax
    add      ebp, r14d
    mov      r8d, r13d
    sub      r8d, ebp
    mov      rdx, qword ptr [win_busy_ring]
    mov      eax, dword ptr [rsp + 80]
    mov      dword ptr [rsp + 40], eax
    mov      dword ptr [rsp + 32], edi
    xor      ecx, ecx
    mov      r9d, esi
    call     place
    mov      ecx, 100
    call     ui_px
    mov      esi, eax
    mov      ecx, 70
    call     ui_px
    mov      r8d, dword ptr [rsp + 84]
    add      eax, r8d
    add      eax, r14d
    sub      r13d, eax
    cmp      r13d, esi
    cmovle   r13d, esi
    mov      rdx, qword ptr [win_title]
    mov      rdi, qword ptr [rsp + 96]
    mov      dword ptr [rsp + 40], edi
    mov      dword ptr [rsp + 32], r13d
    xor      ecx, ecx
    mov      esi, r8d
    mov      r9d, r12d
    call     place
    mov      ecx, 3
    call     ui_px
    mov      r9, rdi
    add      r9d, eax
    add      r9d, r12d
    mov      rdx, qword ptr [win_subtitle]
    mov      rax, qword ptr [rsp + 104]
    mov      dword ptr [rsp + 40], eax
    mov      dword ptr [rsp + 32], r13d
    xor      ecx, ecx
    mov      r8d, esi
    call     place
    mov      esi, dword ptr [rsp + 68]
    add      esi, dword ptr [rsp + 88]
    mov      ecx, 14
    call     ui_px
    mov      ebx, eax
    add      ebx, esi
    mov      ecx, 40
    call     ui_px
    mov      edi, eax
    mov      r14b, 1
    lea      r12, [win_instance]
    mov      rax, qword ptr [rsp + 72]
    mov      esi, eax
L_do_ui_text_size:
    mov      r13d, r14d
    mov      rcx, qword ptr [r12 + 8*r15 + 6720]
    call     ui_text_size
    mov      r14, rax
    mov      ecx, 24
    call     ui_px
    mov      ebp, eax
    add      ebp, r14d
    mov      rdx, qword ptr [r12 + 8*r15 + 6720]
    mov      dword ptr [rsp + 40], edi
    mov      dword ptr [rsp + 32], ebp
    xor      r14d, r14d
    xor      ecx, ecx
    mov      r8d, esi
    mov      r9d, ebx
    call     place
    mov      ecx, 8
    call     ui_px
    add      eax, esi
    add      eax, ebp
    mov      r15d, 1
    mov      esi, eax
    test     r13b, 1
    jne      L_do_ui_text_size
    mov      ecx, 12
    call     ui_px
    mov      esi, eax
    mov      ecx, 2
    call     ui_line_height
    lea      r15d, [rax + 2*rsi]
    add      ebx, edi
    mov      ecx, 6
    call     ui_px
    add      ebx, eax
    ; The tabs only change size, so their pictures stay where they are and can be kept.
    mov      eax, dword ptr [rsp + 120]
    mov      esi, dword ptr [rsp + 124]
    sub      esi, ebx
    sub      esi, r15d
    test     esi, esi
    cmovle   esi, r14d
    mov      rcx, qword ptr [win_panels]
    mov      edi, 20
    mov      dword ptr [rsp + 48], edi
    mov      dword ptr [rsp + 32], eax
    mov      dword ptr [rsp + 40], esi
    mov      r14, qword ptr [__imp_SetWindowPos]
    xor      edx, edx
    xor      r8d, r8d
    mov      r9d, ebx
    call     r14
    mov      eax, dword ptr [rsp + 120]
    mov      rcx, qword ptr [win_panels+10272]
    mov      dword ptr [rsp + 48], edi
    mov      dword ptr [rsp + 40], esi
    mov      dword ptr [rsp + 32], eax
    xor      edx, edx
    xor      r8d, r8d
    mov      r9d, ebx
    call     r14
    mov      rcx, qword ptr [win_background_text]
    call     ui_text_size
    mov      rsi, rax
    mov      r14d, esi
    shr      rsi, 32
    mov      edi, dword ptr [rsp + 124]
    sub      edi, r15d
    mov      ecx, 12
    call     ui_px
    add      edi, eax
    mov      ecx, 2
    call     ui_line_height
    mov      ebx, eax
    mov      ecx, 50
    call     ui_px
    mov      ebp, eax
    mov      r15d, dword ptr [rsp + 120]
    mov      ecx, 20
    call     ui_px
    add      eax, r14d
    mov      r12, qword ptr [rsp + 72]
    lea      eax, [rax + 2*r12]
    sub      r15d, eax
    cmp      r15d, ebp
    cmovle   r15d, ebp
    mov      rdx, qword ptr [win_next_run_text]
    mov      dword ptr [rsp + 40], ebx
    mov      dword ptr [rsp + 32], r15d
    xor      ecx, ecx
    mov      r8d, r12d
    mov      r9d, edi
    call     place
    mov      r8d, dword ptr [rsp + 120]
    add      r12d, r14d
    sub      r8d, r12d
    mov      rdx, qword ptr [win_background_text]
    mov      dword ptr [rsp + 40], esi
    mov      dword ptr [rsp + 32], r14d
    xor      ecx, ecx
    mov      r9d, edi
    call     place
    mov      rax, qword ptr [rsp + 128]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 136
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 128]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
layout_window ENDP

; discovery_thread(LPVOID parameter) -> DWORD WINAPI
discovery_thread PROC PRIVATE FRAME
    push_nv  rsi
    frame_space 32
    .endprolog
    mov      rsi, rcx
    ; Reading Task Scheduler can block. Keep it off the window thread during launch.
    cmp      byte ptr [rcx], 0
    jne      L_do_check_pulsarr_setup
    lea      rcx, [rsi + 27696]
    mov      edx, 200
    call     startup_state
    mov      dword ptr [rsi + 27692], eax
L_do_check_pulsarr_setup:
    lea      rcx, [rsi + 28096]
    call     check_pulsarr_setup
    cmp      byte ptr [rsi + 28096], 1
    jne      L_set_job_has_radarr
    xor      ecx, ecx
    call     pulsarr_requires_api_key
    jmp      L_set_job_has_radarr_2
L_set_job_has_radarr:
    xor      eax, eax
L_set_job_has_radarr_2:
    mov      byte ptr [rsi + 4], al
    cmp      byte ptr [rsi], 0
    je       L_do_str_blank
    mov      byte ptr [rsi + 1], 1
    jmp      L_do_discover_api_key
L_do_str_blank:
    lea      rcx, [rsi + 8342]
    call     str_blank
    mov      byte ptr [rsi + 1], al
    test     al, al
    je       L_set_job_has_sonarr
L_do_discover_api_key:
    lea      r9, [rsi + 14942]
    lea      rdx, [rsi + 6]
    mov      ecx, 2
    xor      r8d, r8d
    call     discover_api_key
L_set_job_has_sonarr:
    cmp      byte ptr [rsi], 0
    je       L_do_str_blank_2
    mov      byte ptr [rsi + 2], 1
    jmp      L_do_discover_api_key_2
L_do_str_blank_2:
    lea      rcx, [rsi + 10542]
    call     str_blank
    mov      byte ptr [rsi + 2], al
    test     al, al
    je       L_set_job_has_pulsarr_key
L_do_discover_api_key_2:
    lea      r9, [rsi + 19192]
    lea      rdx, [rsi + 4174]
    mov      ecx, 3
    xor      r8d, r8d
    call     discover_api_key
L_set_job_has_pulsarr_key:
    cmp      byte ptr [rsi + 4], 1
    jne      L_test_job_has_pulsarr_key
    cmp      byte ptr [rsi], 0
    je       L_do_str_blank_3
    mov      byte ptr [rsi + 3], 1
    jmp      L_do_discover_pulsarr_api_key
L_test_job_has_pulsarr_key:
    mov      byte ptr [rsi + 3], 0
    jmp      L_do_PostMessageW
L_do_str_blank_3:
    lea      rcx, [rsi + 12742]
    call     str_blank
    mov      byte ptr [rsi + 3], al
    test     al, al
    je       L_do_PostMessageW
L_do_discover_pulsarr_api_key:
    lea      rdx, [rsi + 23442]
    xor      ecx, ecx
    call     discover_pulsarr_api_key
L_do_PostMessageW:
    mov      rcx, qword ptr [win_window]
    mov      edx, WM_APP_DISCOVERY
    xor      r8d, r8d
    mov      r9, rsi
    call     qword ptr [__imp_PostMessageW]
    test     eax, eax
    jne      L_return
    mov      r8d, 30148
    mov      rcx, rsi
    xor      edx, edx
    call     fill_bytes
    mov      rcx, rsi
    call     xfree
L_return:
    xor      eax, eax
    add      rsp, 32
    pop      rsi
    ret
discovery_thread ENDP

END
