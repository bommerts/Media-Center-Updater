; Check versions, verify downloads, detect activity and install media app updates.
; The coordinator calls the provider through its check, install and activity callbacks.
; Installations hold a shared lock and check activity again after downloading.
include native.inc

EXTERN app_data_directory:PROC
EXTERN app_is_development:PROC
EXTERN app_key:PROC
EXTERN app_name:PROC
EXTERN check_pulsarr_setup:PROC
EXTERN check_stack_cookie:PROC
EXTERN copy_bytes:PROC
EXTERN dir_create:PROC
EXTERN discover_api_key:PROC
EXTERN err_set:PROC
EXTERN file_exists:PROC
EXTERN file_hash:PROC
EXTERN file_is_64bit_program:PROC
EXTERN file_read_all:PROC
EXTERN file_signature_trusted:PROC
EXTERN file_write_all:PROC
EXTERN files_prune:PROC
EXTERN fill_bytes:PROC
EXTERN folder_local_app_data:PROC
EXTERN http_check:PROC
EXTERN http_response_free:PROC
EXTERN http_send:PROC
EXTERN installer_lock:PROC
EXTERN is_administrator:PROC
EXTERN json_free:PROC
EXTERN json_get:PROC
EXTERN json_int:PROC
EXTERN json_is_true:PROC
EXTERN json_parse_utf8:PROC
EXTERN json_string:PROC
EXTERN json_text:PROC
EXTERN json_write_string:PROC
EXTERN new_guid_text:PROC
EXTERN path_change_extension:PROC
EXTERN path_dirname:PROC
EXTERN path_filename:PROC
EXTERN path_is_absolute:PROC
EXTERN path_join:PROC
EXTERN probe_stack:PROC
EXTERN proc_command_line:PROC
EXTERN proc_find:PROC
EXTERN proc_image_path:PROC
EXTERN proc_install:PROC
EXTERN proc_restart:PROC
EXTERN proc_restart_token:PROC
EXTERN proc_split_command_line:PROC
EXTERN proc_wmi_command_line:PROC
EXTERN pulsarr_data_directory:PROC
EXTERN pulsarr_env_values:PROC
EXTERN reg_key_exists:PROC
EXTERN reg_read_string:PROC
EXTERN result_set:PROC
EXTERN sb_append:PROC
EXTERN sb_free:PROC
EXTERN sb_init:PROC
EXTERN service_ensure_running:PROC
EXTERN service_state:PROC
EXTERN service_stop:PROC
EXTERN service_wait_state:PROC
EXTERN str_blank:PROC
EXTERN str_cat:PROC
EXTERN str_copy:PROC
EXTERN str_fmt:PROC
EXTERN str_has_control:PROC
EXTERN str_iends:PROC
EXTERN str_ieq:PROC
EXTERN str_istarts:PROC
EXTERN str_trim:PROC
EXTERN str_trim_chars:PROC
EXTERN str_vfmt:PROC
EXTERN url_escape_data:PROC
EXTERN url_format:PROC
EXTERN url_is_http:PROC
EXTERN url_parse:PROC
EXTERN url_resolve:PROC
EXTERN utf8_to_wide:PROC
EXTERN wide_class:PROC
EXTERN wide_compare:PROC
EXTERN wide_find:PROC
EXTERN wide_find_any:PROC
EXTERN wide_find_last:PROC
EXTERN wide_length:PROC
EXTERN wide_ncompare:PROC
EXTERN wide_nlength:PROC
EXTERN wide_search:PROC
EXTERN wide_to_utf8:PROC
EXTERN wide_token:PROC
EXTERN xalloc:PROC
EXTERN xfree:PROC
EXTERN __imp_CloseHandle:QWORD
EXTERN __imp_CompareStringOrdinal:QWORD
EXTERN __imp_DeleteFileW:QWORD
EXTERN __imp_GetEnvironmentVariableW:QWORD
EXTERN __imp_GetLastError:QWORD
EXTERN __imp_GetTickCount64:QWORD
EXTERN __imp_LocalFree:QWORD
EXTERN __imp_RegCloseKey:QWORD
EXTERN __imp_RegEnumKeyExW:QWORD
EXTERN __imp_RegOpenKeyExW:QWORD
EXTERN __imp_Sleep:QWORD
EXTERN stack_cookie:QWORD

.const
align 16
s_global_mediacenterupdater_install LABEL BYTE
    wide     "Global\MediaCenterUpdater.Install"
    dw       0
align 8
s_http_127_0_0_1_32400 LABEL BYTE
    wide     "http://127.0.0.1:32400/"
    dw       0
align 8
s_downloads LABEL BYTE
    wide     "Downloads"
    dw       0
align 8
s_exe LABEL BYTE
    wide     "*.exe"
    dw       0
align 8
s_s_log LABEL BYTE
    wide     "%s-*.log"
    dw       0
align 16
s_the_final_activity_check_did_not_finish_in_time LABEL BYTE
    wide     "The final activity check did not finish in time."
    dw       0
align 8
s_update_waiting_s LABEL BYTE
    wide     "Update waiting: %s"
    dw       0
align 8
s_the_new_version_was_verified LABEL BYTE
    wide     "The new version was verified."
    dw       0
align 16
s_the_s_service_could_not_be_restarted_check_wind LABEL BYTE
    wide     "The %s service could not be restarted. Check Windows Services. %s"
    dw       0
align 8
s_mediacontainer LABEL BYTE
    wide     "MediaContainer"
    dw       0
align 8
s_metadata LABEL BYTE
    wide     "Metadata"
    dw       0
align 8
s_size LABEL BYTE
    wide     "size"
    dw       0
align 8
read_sabnzbd_config_names LABEL BYTE
    dq       s_host
    dq       s_enable_https
    dq       s_https_port
    dq       s_port
    dq       s_url_base
    dq       s_api_key
align 8
s_host LABEL BYTE
    wide     "host"
    dw       0
align 8
s_enable_https LABEL BYTE
    wide     "enable_https"
    dw       0
align 8
s_https_port LABEL BYTE
    wide     "https_port"
    dw       0
align 8
s_port LABEL BYTE
    wide     "port"
    dw       0
align 8
s_url_base LABEL BYTE
    wide     "url_base"
    dw       0
align 8
s_api_key LABEL BYTE
    wide     "api_key"
    dw       0
align 8
s_misc LABEL BYTE
    wide     "[misc]"
    dw       0
align 4
s_quote LABEL BYTE
    dw       quote_ch, 0
align 8
s_127_0_0_1 LABEL BYTE
    wide     "127.0.0.1"
    dw       0
align 8
s_0_0_0_0 LABEL BYTE
    wide     "0.0.0.0"
    dw       0
align 4
s_punctuation LABEL BYTE
    wide     "::"
    dw       0
align 8
s_punctuation_2 LABEL BYTE
    wide     "[::]"
    dw       0
align 8
s_localhost LABEL BYTE
    wide     "localhost"
    dw       0
align 4
s_1 LABEL BYTE
    wide     "1"
    dw       0
align 8
s_sabnzbd LABEL BYTE
    wide     "/sabnzbd"
    dw       0
align 4
s_slash LABEL BYTE
    wide     "/"
    dw       0
align 8
s_s LABEL BYTE
    wide     "/%s"
    dw       0
align 8
s_listenport LABEL BYTE
    wide     "listenPort"
    dw       0
align 8
s_basepath LABEL BYTE
    wide     "basePath"
    dw       0
align 16
s_the_update_service_timed_out_the_next_check_can LABEL BYTE
    wide     "The update service timed out. The next check can retry."
    dw       0
align 16
s_the_update_service_could_not_be_reached_check_t LABEL BYTE
    wide     "The update service could not be reached. Check the address and network connection."
    dw       0
align 16
s_windows_denied_access_check_the_application_ins LABEL BYTE
    wide     "Windows denied access. Check the application installation and administrator permissions."
    dw       0
align 16
s_the_update_could_not_be_completed_safely_check LABEL BYTE
    wide     "The update could not be completed safely. Check the installation, settings, and publisher availability."
    dw       0
align 4
s_empty LABEL BYTE
    db       2 dup(0)
align 4
s_space LABEL BYTE
    wide     " "
    dw       0
align 16
s_could_not_check_whether_s_is_in_use_so_the_upda LABEL BYTE
    wide     "Could not check whether %s is in use, so the update was not installed.%s%s"
    dw       0
align 2
k_check_plex_usage_headers LABEL BYTE
    dw       65
    dw       99
    dw       99
    dw       101
    dw       112
    dw       116
    dw       58
    dw       32
    dw       97
    dw       112
    dw       112
    dw       108
    dw       105
    dw       99
    dw       97
    dw       116
    dw       105
    dw       111
    dw       110
    dw       47
    dw       106
    dw       115
    dw       111
    dw       110
    dw       13
    dw       10
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
    dw       0
align 8
s_sstatus_sessions LABEL BYTE
    wide     "%sstatus/sessions"
    dw       0
align 8
s_plexonlinetoken LABEL BYTE
    wide     "PlexOnlineToken"
    dw       0
align 16
s_software_plex_inc_plex_media_server LABEL BYTE
    wide     "Software\Plex, Inc.\Plex Media Server"
    dw       0
align 8
s_x_plex_token LABEL BYTE
    wide     "X-Plex-Token"
    dw       0
align 16
s_plex_did_not_allow_the_check_make_sure_plex_med LABEL BYTE
    wide     "Plex did not allow the check. Make sure Plex Media Server is signed in on this PC under the same Windows accou"
    wide     "nt."
    dw       0
align 16
s_the_response_was_not_understood LABEL BYTE
    wide     "The response was not understood."
    dw       0
align 16
s_plex_returned_an_unexpected_response LABEL BYTE
    wide     "Plex returned an unexpected response."
    dw       0
align 8
s_plex_is_streaming_1_item LABEL BYTE
    wide     "Plex is streaming 1 item."
    dw       0
align 8
s_plex_is_streaming_d_items LABEL BYTE
    wide     "Plex is streaming %d items."
    dw       0
align 8
s_plex_has_no_active_streams LABEL BYTE
    wide     "Plex has no active streams."
    dw       0
align 16
s_the_request_could_not_be_built LABEL BYTE
    wide     "The request could not be built."
    dw       0
align 8
s_s_s LABEL BYTE
    wide     "%s: %s"
    dw       cr_ch, lf_ch, 0
align 16
s_the_application_address_redirected_enter_its_di LABEL BYTE
    wide     "The application address redirected. Enter its direct address; credentials are not forwarded to redirects."
    dw       0
align 16
s_access_was_denied_check_the_api_key_or_wait_for LABEL BYTE
    wide     "Access was denied. Check the API key or wait for the publisher's request limit to reset."
    dw       0
align 16
s_the_update_service_returned_http_d LABEL BYTE
    wide     "The update service returned HTTP %d."
    dw       0
align 16
check_sabnzbd_usage_busy_history LABEL BYTE
    dq       s_queued
    dq       s_quickcheck
    dq       s_verifying
    dq       s_repairing
    dq       s_fetching
    dq       s_extracting
    dq       s_moving
    dq       s_running
align 8
s_queued LABEL BYTE
    wide     "Queued"
    dw       0
align 8
s_quickcheck LABEL BYTE
    wide     "QuickCheck"
    dw       0
align 8
s_verifying LABEL BYTE
    wide     "Verifying"
    dw       0
align 8
s_repairing LABEL BYTE
    wide     "Repairing"
    dw       0
align 8
s_fetching LABEL BYTE
    wide     "Fetching"
    dw       0
align 8
s_extracting LABEL BYTE
    wide     "Extracting"
    dw       0
align 8
s_moving LABEL BYTE
    wide     "Moving"
    dw       0
align 8
s_running LABEL BYTE
    wide     "Running"
    dw       0
align 16
s_sabnzbd_s_settings_file_sabnzbd_ini_was_not_fou LABEL BYTE
    wide     "SABnzbd's settings file (sabnzbd.ini) was not found."
    dw       0
align 16
s_sabnzbd_s_settings_file_could_not_be_read LABEL BYTE
    wide     "SABnzbd's settings file could not be read."
    dw       0
align 16
s_sabnzbd_s_settings_file_has_no_api_key LABEL BYTE
    wide     "SABnzbd's settings file has no API key."
    dw       0
align 8
s_queue LABEL BYTE
    wide     "queue"
    dw       0
align 8
s_noofslots_total LABEL BYTE
    wide     "noofslots_total"
    dw       0
align 8
s_noofslots LABEL BYTE
    wide     "noofslots"
    dw       0
align 16
s_sabnzbd_did_not_report_a_valid_queue_size LABEL BYTE
    wide     "SABnzbd did not report a valid queue size."
    dw       0
align 8
s_paused LABEL BYTE
    wide     "paused"
    dw       0
align 8
s_sabnzbd_is_downloading_1_item LABEL BYTE
    wide     "SABnzbd is downloading 1 item."
    dw       0
align 16
s_sabnzbd_is_downloading_d_items LABEL BYTE
    wide     "SABnzbd is downloading %d items."
    dw       0
align 8
s_history LABEL BYTE
    wide     "history"
    dw       0
align 8
s_slots LABEL BYTE
    wide     "slots"
    dw       0
align 16
s_sabnzbd_did_not_return_its_history_list LABEL BYTE
    wide     "SABnzbd did not return its history list."
    dw       0
align 8
s_status LABEL BYTE
    wide     "status"
    dw       0
align 16
s_sabnzbd_returned_an_incomplete_history_entry LABEL BYTE
    wide     "SABnzbd returned an incomplete history entry."
    dw       0
align 16
s_sabnzbd_is_checking_or_unpacking_a_finished_dow LABEL BYTE
    wide     "SABnzbd is checking or unpacking a finished download."
    dw       0
align 16
s_sabnzbd_has_no_active_downloads LABEL BYTE
    wide     "SABnzbd has no active downloads."
    dw       0
align 8
s_appparameters LABEL BYTE
    wide     "AppParameters"
    dw       0
align 16
s_system_currentcontrolset_services_sabnzbd_param LABEL BYTE
    wide     "SYSTEM\CurrentControlSet\Services\SABnzbd\Parameters"
    dw       0
align 8
s_sabnzbd_s LABEL BYTE
    wide     "sabnzbd %s"
    dw       0
align 4
s_f LABEL BYTE
    wide     "-f"
    dw       0
align 8
s_config_file LABEL BYTE
    wide     "--config-file"
    dw       0
align 8
s_sabnzbd_2 LABEL BYTE
    wide     "sabnzbd"
    dw       0
align 8
s_sabnzbd_ini LABEL BYTE
    wide     "sabnzbd.ini"
    dw       0
align 4
s_right_bracket LABEL BYTE
    wide     "]"
    dw       0
align 4
s_left_bracket LABEL BYTE
    wide     "["
    dw       0
align 8
s_https LABEL BYTE
    wide     "https"
    dw       0
align 8
s_http LABEL BYTE
    wide     "http"
    dw       0
align 16
s_s_s_s_s_d_s_api_mode_s_output_json_limit_20_api LABEL BYTE
    wide     "%s://%s%s%s:%d%s/api?mode=%s&output=json&limit=20&apikey=%s"
    dw       0
align 8
s_x_api_key LABEL BYTE
    wide     "X-Api-Key"
    dw       0
align 16
check_arr_usage_routine LABEL BYTE
    dq       s_refreshmonitoreddownloads
    dq       s_checkhealth
    dq       s_messagingcleanup
    dq       s_housekeeping
    dq       s_rsssync
    dq       s_applicationupdatecheck
    dq       s_importlistsync
    dq       s_cleanuprecyclebin
    dq       s_backup
align 8
s_refreshmonitoreddownloads LABEL BYTE
    wide     "RefreshMonitoredDownloads"
    dw       0
align 8
s_checkhealth LABEL BYTE
    wide     "CheckHealth"
    dw       0
align 8
s_messagingcleanup LABEL BYTE
    wide     "MessagingCleanup"
    dw       0
align 8
s_housekeeping LABEL BYTE
    wide     "Housekeeping"
    dw       0
align 8
s_rsssync LABEL BYTE
    wide     "RssSync"
    dw       0
align 8
s_applicationupdatecheck LABEL BYTE
    wide     "ApplicationUpdateCheck"
    dw       0
align 8
s_importlistsync LABEL BYTE
    wide     "ImportListSync"
    dw       0
align 8
s_cleanuprecyclebin LABEL BYTE
    wide     "CleanUpRecycleBin"
    dw       0
align 8
s_backup LABEL BYTE
    wide     "Backup"
    dw       0
align 8
s_s_s_api_key_is_missing LABEL BYTE
    wide     "%s's API key is missing."
    dw       0
align 8
s_api_v3_command LABEL BYTE
    wide     "api/v3/command"
    dw       0
align 8
s_name LABEL BYTE
    wide     "name"
    dw       0
align 16
s_the_application_returned_an_incomplete_task_lis LABEL BYTE
    wide     "The application returned an incomplete task list."
    dw       0
align 8
s_started LABEL BYTE
    wide     "started"
    dw       0
align 8
s_commandname LABEL BYTE
    wide     "commandName"
    dw       0
align 4
s_punctuation_3 LABEL BYTE
    wide     ", "
    dw       0
align 8
s_s_is_running_s LABEL BYTE
    wide     "%s is running: %s."
    dw       0
align 8
s_s_is_not_running_any_tasks LABEL BYTE
    wide     "%s is not running any tasks."
    dw       0
align 16
s_enter_an_http_or_https_application_address_with LABEL BYTE
    wide     "Enter an HTTP or HTTPS application address without embedded credentials, a query, or a fragment."
    dw       0
align 8
s_punctuation_4 LABEL BYTE
    wide     ":?#"
    dw       0
align 16
s_the_address_could_not_be_built LABEL BYTE
    wide     "The address could not be built."
    dw       0
align 16
s_http_127_0_0_1_d_s_v1_watchlist_workflow_status LABEL BYTE
    wide     "http://127.0.0.1:%d%s/v1/watchlist-workflow/status"
    dw       0
align 8
s_x_api_key_2 LABEL BYTE
    wide     "X-API-Key"
    dw       0
align 16
s_pulsarr_turned_the_check_away_because_it_needs LABEL BYTE
    wide     "Pulsarr turned the check away because it needs an API key. In Settings under Wait while apps are in use, choos"
    wide     "e Find key, or paste a key from Pulsarr's Utilities "
    dw       8594
    wide     " API Keys."
    dw       0
align 8
s_starting LABEL BYTE
    wide     "starting"
    dw       0
align 8
s_stopping LABEL BYTE
    wide     "stopping"
    dw       0
align 8
s_pulsarr_is_syncing_watchlists LABEL BYTE
    wide     "Pulsarr is syncing watchlists."
    dw       0
align 8
s_running_2 LABEL BYTE
    wide     "running"
    dw       0
align 8
s_stopped LABEL BYTE
    wide     "stopped"
    dw       0
align 16
s_pulsarr_is_not_starting_or_stopping LABEL BYTE
    wide     "Pulsarr is not starting or stopping."
    dw       0
align 16
s_pulsarr_did_not_return_a_recognized_workflow_st LABEL BYTE
    wide     "Pulsarr did not return a recognized workflow status."
    dw       0
align 16
s_this_application_s_api_key_was_not_found_automa LABEL BYTE
    wide     "This application's API key was not found automatically. In Settings, choose Retrieve API keys, or copy its key"
    wide     " from the application's Settings "
    dw       gt_ch
    wide     " General "
    dw       gt_ch
    wide     " Security page."
    dw       0
align 8
s_api_v3_system_status LABEL BYTE
    wide     "api/v3/system/status"
    dw       0
align 8
s_version LABEL BYTE
    wide     "version"
    dw       0
align 16
s_the_update_service_returned_an_overlong_value LABEL BYTE
    wide     "The update service returned an overlong value."
    dw       0
align 16
s_the_application_returned_an_unrecognized_instal LABEL BYTE
    wide     "The application returned an unrecognized installed version."
    dw       0
align 8
s_packageupdatemechanism LABEL BYTE
    wide     "packageUpdateMechanism"
    dw       0
align 8
s_isdocker LABEL BYTE
    wide     "isDocker"
    dw       0
align 8
s_builtin LABEL BYTE
    wide     "builtIn"
    dw       0
align 4
s_0 LABEL BYTE
    wide     "0"
    dw       0
align 16
s_this_installation_uses_an_external_package_or_c LABEL BYTE
    wide     "This installation uses an external package or container updater. Its installation is left unchanged."
    dw       0
align 8
s_api_v3_update LABEL BYTE
    wide     "api/v3/update"
    dw       0
align 8
s_latest LABEL BYTE
    wide     "latest"
    dw       0
align 16
s_the_application_s_update_service_reports_no_new LABEL BYTE
    wide     "The application's update service reports no newer release."
    dw       0
align 16
s_the_application_returned_an_unrecognized_versio LABEL BYTE
    wide     "The application returned an unrecognized version."
    dw       0
align 8
s_installable LABEL BYTE
    wide     "installable"
    dw       0
align 16
s_a_newer_version_exists_but_the_application_s_up LABEL BYTE
    wide     "A newer version exists, but the application's update service says it cannot be installed automatically. Check "
    wide     "System "
    dw       gt_ch
    wide     " Updates in the application."
    dw       0
align 16
s_an_update_is_available_on_the_application_s_con LABEL BYTE
    wide     "An update is available on the application's configured release branch."
    dw       0
align 16
s_the_application_s_configured_release_branch_is LABEL BYTE
    wide     "The application's configured release branch is current."
    dw       0
align 16
s_a_previous_installer_is_running_or_its_outcome LABEL BYTE
    wide     "A previous installer is running or its outcome is unverified. Automatic retries are paused to avoid overlappin"
    wide     "g installations. Check the application and its installer log."
    dw       0
align 16
s_no_supported_native_windows_installation_was_fo LABEL BYTE
    wide     "No supported native Windows installation was found. Docker and source installations are not changed."
    dw       0
align 16
s_the_installed_version_could_not_be_determined_s LABEL BYTE
    wide     "The installed version could not be determined safely."
    dw       0
align 16
s_the_registered_application_files_were_not_found LABEL BYTE
    wide     "The registered application files were not found. Repair its Windows installation first."
    dw       0
align 16
s_the_installed_application_is_not_a_recognized_w LABEL BYTE
    wide     "The installed application is not a recognized Windows executable."
    dw       0
align 16
s_sabnzbd_s_current_windows_installer_is_64_bit_m LABEL BYTE
    wide     "SABnzbd's current Windows installer is 64-bit. Migrate this 32-bit installation manually first."
    dw       0
align 16
s_https_plex_tv_api_downloads_5_json LABEL BYTE
    wide     "https://plex.tv/api/downloads/5.json"
    dw       0
align 8
s_releases LABEL BYTE
    wide     "releases"
    dw       0
align 8
s_windows LABEL BYTE
    wide     "Windows"
    dw       0
align 8
s_computer LABEL BYTE
    wide     "computer"
    dw       0
align 8
s_windows_x86_64 LABEL BYTE
    wide     "windows-x86_64"
    dw       0
align 8
s_windows_x86 LABEL BYTE
    wide     "windows-x86"
    dw       0
align 8
s_build LABEL BYTE
    wide     "build"
    dw       0
align 16
s_plex_has_no_public_windows_release_for_this_ins LABEL BYTE
    wide     "Plex has no public Windows release for this installed architecture."
    dw       0
align 8
s_url LABEL BYTE
    wide     "url"
    dw       0
align 8
s_checksum LABEL BYTE
    wide     "checksum"
    dw       0
align 16
s_the_official_plex_feed_did_not_provide_a_valid LABEL BYTE
    wide     "The official Plex feed did not provide a valid checksum."
    dw       0
align 16
s_this_older_plex_installer_requires_a_manual_upg LABEL BYTE
    wide     "This older Plex installer requires a manual upgrade. Current 64-bit releases are supported."
    dw       0
align 16
s_https_api_github_com_repos_sabnzbd_sabnzbd_rele LABEL BYTE
    wide     "https://api.github.com/repos/sabnzbd/sabnzbd/releases/latest"
    dw       0
align 16
s_https_api_github_com_repos_jamcalli_pulsarr_rel LABEL BYTE
    wide     "https://api.github.com/repos/jamcalli/Pulsarr/releases/latest"
    dw       0
align 8
s_prerelease LABEL BYTE
    wide     "prerelease"
    dw       0
align 8
s_draft LABEL BYTE
    wide     "draft"
    dw       0
align 8
s_assets LABEL BYTE
    wide     "assets"
    dw       0
align 16
s_the_release_feed_did_not_return_a_stable_publis LABEL BYTE
    wide     "The release feed did not return a stable published release."
    dw       0
align 8
s_tag_name LABEL BYTE
    wide     "tag_name"
    dw       0
align 8
s_sabnzbd_s_win_setup_exe LABEL BYTE
    wide     "SABnzbd-%s-win-setup.exe"
    dw       0
align 16
s_pulsarr_v_s_windows_x64_setup_exe LABEL BYTE
    wide     "pulsarr-v%s-windows-x64-setup.exe"
    dw       0
align 16
s_the_latest_stable_release_has_no_supported_wind LABEL BYTE
    wide     "The latest stable release has no supported Windows installer."
    dw       0
align 8
s_browser_download_url LABEL BYTE
    wide     "browser_download_url"
    dw       0
align 8
s_digest LABEL BYTE
    wide     "digest"
    dw       0
align 8
s_sha256 LABEL BYTE
    wide     "sha256:"
    dw       0
align 16
s_the_official_release_did_not_provide_a_sha_256 LABEL BYTE
    wide     "The official release did not provide a SHA-256 digest. Installation was disabled."
    dw       0
align 16
s_the_published_version_could_not_be_compared_saf LABEL BYTE
    wide     "The published version could not be compared safely."
    dw       0
align 16
s_a_stable_update_is_available_from_the_official LABEL BYTE
    wide     "A stable update is available from the official publisher."
    dw       0
align 16
s_the_installed_version_is_current_or_newer_than LABEL BYTE
    wide     "The installed version is current or newer than the public release."
    dw       0
align 8
find_installation_hives LABEL BYTE
    dq       -7FFFFFFEh
    dq       -7FFFFFFFh
align 8
find_installation_views LABEL BYTE
    dd       256
    dd       512
align 16
s_software_microsoft_windows_currentversion_unins LABEL BYTE
    wide     "SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall"
    dw       0
align 8
s_sabnzbd_3 LABEL BYTE
    wide     "SABnzbd"
    dw       0
align 16
s_b8a42c5e_7d91_4f8c_b5e3_9a7c6d8e2f10__is1 LABEL BYTE
    wide     "{B8A42C5E-7D91-4F8C-B5E3-9A7C6D8E2F10}_is1"
    dw       0
align 8
s_displayname LABEL BYTE
    wide     "DisplayName"
    dw       0
align 8
s_plex_media_server LABEL BYTE
    wide     "Plex Media Server"
    dw       0
align 8
s_installlocation LABEL BYTE
    wide     "InstallLocation"
    dw       0
align 8
s_software_sabnzbd LABEL BYTE
    wide     "SOFTWARE\SABnzbd"
    dw       0
align 8
s_uninstallstring LABEL BYTE
    wide     "UninstallString"
    dw       0
align 8
s_exe_2 LABEL BYTE
    wide     ".exe"
    dw       0
align 8
s_programw6432 LABEL BYTE
    wide     "ProgramW6432"
    dw       0
align 8
s_programfiles_x86 LABEL BYTE
    wide     "ProgramFiles(x86)"
    dw       0
align 8
s_plex LABEL BYTE
    wide     "Plex"
    dw       0
align 16
s_the_application_s_registered_installation_direc LABEL BYTE
    wide     "The application's registered installation directory is not an absolute path."
    dw       0
align 8
s_displayversion LABEL BYTE
    wide     "DisplayVersion"
    dw       0
align 8
s_plex_media_server_exe LABEL BYTE
    wide     "Plex Media Server.exe"
    dw       0
align 8
s_sabnzbd_exe LABEL BYTE
    wide     "SABnzbd.exe"
    dw       0
align 8
s_pulsarr_service_exe LABEL BYTE
    wide     "pulsarr-service.exe"
    dw       0
align 8
s_inno_setup_selected_tasks LABEL BYTE
    wide     "Inno Setup: Selected Tasks"
    dw       0
align 8
s_version_2 LABEL BYTE
    wide     "Version"
    dw       0
align 8
s_installerpath LABEL BYTE
    wide     "InstallerPath"
    dw       0
align 16
s_a_previous_installer_record_is_invalid_automati LABEL BYTE
    wide     "A previous installer record is invalid. Automatic updates are paused until its state is reviewed."
    dw       0
align 16
s_a_version_could_not_be_compared_safely LABEL BYTE
    wide     "A version could not be compared safely."
    dw       0
align 8
s_pending LABEL BYTE
    wide     "Pending"
    dw       0
align 8
s_s_json LABEL BYTE
    wide     "%s.json"
    dw       0
align 16
s_https_downloads_plex_tv_plex_media_server_new LABEL BYTE
    wide     "https://downloads.plex.tv/plex-media-server-new/"
    dw       0
align 16
s_https_github_com_sabnzbd_sabnzbd_releases_downl LABEL BYTE
    wide     "https://github.com/sabnzbd/sabnzbd/releases/download/"
    dw       0
align 16
s_https_github_com_jamcalli_pulsarr_releases_down LABEL BYTE
    wide     "https://github.com/jamcalli/Pulsarr/releases/download/"
    dw       0
align 8
s_unsupported_windows_installer LABEL BYTE
    wide     "Unsupported Windows installer."
    dw       0
align 4
s_punctuation_5 LABEL BYTE
    wide     "/."
    dw       0
align 16
s_the_release_address_was_not_understood LABEL BYTE
    wide     "The release address was not understood."
    dw       0
align 16
s_the_release_contained_an_unsupported_installer LABEL BYTE
    wide     "The release contained an unsupported installer URL."
    dw       0
align 16
s_development_copies_only_check_for_updates_use_t LABEL BYTE
    wide     "Development copies only check for updates. Use the installed updater to install them."
    dw       0
align 16
s_update_waiting_another_installation_may_still_b LABEL BYTE
    wide     "Update waiting: another installation may still be running."
    dw       0
align 16
s_restart_media_center_updater_as_administrator_t LABEL BYTE
    wide     "Restart Media Center Updater as administrator to install Windows updates automatically."
    dw       0
align 8
install_arr_body LABEL BYTE
    db       '{"name":"ApplicationUpdate","installMajorUpdate":true}', 0
align 16
s_content_type_application_json_charset_utf_8 LABEL BYTE
    wide     "Content-Type: application/json; charset=utf-8"
    dw       cr_ch, lf_ch, 0
align 8
s_post LABEL BYTE
    wide     "POST"
    dw       0
align 4
s_id LABEL BYTE
    wide     "id"
    dw       0
align 8
s_the_update_took_too_long LABEL BYTE
    wide     "The update took too long."
    dw       0
align 16
s_update_installed_and_the_running_application_re LABEL BYTE
    wide     "Update installed and the running application responded with the new version."
    dw       0
align 8
s_api_v3_command_d LABEL BYTE
    wide     "api/v3/command/%d"
    dw       0
align 8
s_failed LABEL BYTE
    wide     "failed"
    dw       0
align 16
s_the_application_s_updater_failed_check_its_syst LABEL BYTE
    wide     "The application's updater failed. Check its System "
    dw       gt_ch
    wide     " Logs page for details."
    dw       0
align 16
s_the_update_was_requested_but_the_new_running_ve LABEL BYTE
    wide     "The update was requested, but the new running version was not verified within five minutes. It may still be ap"
    wide     "plying. Check the application before retrying."
    dw       0
align 16
s_the_windows_installation_was_removed_before_upd LABEL BYTE
    wide     "The Windows installation was removed before updating."
    dw       0
align 16
s_the_download_folder_could_not_be_created LABEL BYTE
    wide     "The download folder could not be created."
    dw       0
align 8
s_s_s_exe LABEL BYTE
    wide     "%s-%s.exe"
    dw       0
align 8
s_pulsarr LABEL BYTE
    wide     "pulsarr"
    dw       0
align 16
s_the_service_is_changing_state_or_cannot_be_chec LABEL BYTE
    wide     "The service is changing state or cannot be checked. Try again when it is running or stopped."
    dw       0
align 16
s_multiple_sabnzbd_instances_are_running_automati LABEL BYTE
    wide     "Multiple SABnzbd instances are running. Automatic installation is disabled to preserve their separate settings"
    wide     "."
    dw       0
align 4
s_s_2 LABEL BYTE
    wide     "/S"
    dw       0
align 8
s_log LABEL BYTE
    wide     ".log"
    dw       0
align 8
s_log_s LABEL BYTE
    wide     "/LOG=%s"
    dw       0
align 8
s_verysilent LABEL BYTE
    wide     "/VERYSILENT"
    dw       0
align 8
s_suppressmsgboxes LABEL BYTE
    wide     "/SUPPRESSMSGBOXES"
    dw       0
align 8
s_sp LABEL BYTE
    wide     "/SP-"
    dw       0
align 8
s_norestart LABEL BYTE
    wide     "/NORESTART"
    dw       0
align 8
s_restartexitcode_3010 LABEL BYTE
    wide     "/RESTARTEXITCODE=3010"
    dw       0
align 8
s_components_main_service LABEL BYTE
    wide     "/COMPONENTS=main,service"
    dw       0
align 16
s_pulsarr_s_saved_installation_options_could_not LABEL BYTE
    wide     "Pulsarr's saved installation options could not be read. Run its current installer once interactively before en"
    wide     "abling automatic updates."
    dw       0
align 8
s_tasks LABEL BYTE
    wide     "/TASKS="
    dw       0
align 4
s_comma LABEL BYTE
    wide     ","
    dw       0
align 8
s_startafterinstall LABEL BYTE
    wide     "startafterinstall"
    dw       0
align 16
s_the_application_s_windows_service_could_not_be LABEL BYTE
    wide     "The application's Windows service could not be stopped for the update (error %lu). Nothing was installed."
    dw       0
align 16
s_the_application_s_windows_service_did_not_finis LABEL BYTE
    wide     "The application's Windows service did not finish stopping within a minute. Nothing was installed."
    dw       0
align 8
s_version_3 LABEL BYTE
    wide     "{"
    dw       quote_ch
    wide     "Version"
    dw       quote_ch
    wide     ":"
    dw       0
align 8
s_installerpath_2 LABEL BYTE
    wide     ","
    dw       quote_ch
    wide     "InstallerPath"
    dw       quote_ch
    wide     ":"
    dw       0
align 4
s_punctuation_6 LABEL BYTE
    wide     "}"
    dw       0
align 16
s_the_installer_record_could_not_be_written LABEL BYTE
    wide     "The installer record could not be written."
    dw       0
align 16
s_the_installer_is_still_running_after_fifteen_mi LABEL BYTE
    wide     "The installer is still running after fifteen minutes. Other installs will wait for it to finish."
    dw       0
align 16
s_windows_could_not_start_the_installer LABEL BYTE
    wide     "Windows could not start the installer."
    dw       0
align 16
s_the_official_installer_returned_error_lu_check LABEL BYTE
    wide     "The official installer returned error %lu. Check the application's installation log."
    dw       0
align 16
s_the_installer_finished_but_windows_did_not_repo LABEL BYTE
    wide     "The installer finished, but Windows did not report the expected new version. Check the application before retr"
    wide     "ying."
    dw       0
align 16
s_the_new_version_is_installed_windows_reports_th LABEL BYTE
    wide     "The new version is installed. Windows reports that a restart is required; no restart was performed."
    dw       0
align 16
s_update_installed_windows_could_not_restart_the LABEL BYTE
    wide     "Update installed. Windows could not restart the app with standard permissions (%s). Open it manually."
    dw       0
align 16
s_update_installed_windows_could_not_restart_the_2 LABEL BYTE
    wide     "Update installed. Windows could not restart the app with standard permissions. Open it manually."
    dw       0
align 16
s_the_new_version_installed_but_the_previously_ru LABEL BYTE
    wide     "The new version installed, but the previously running application did not stay running."
    dw       0
align 16
s_the_new_installed_version_was_verified_previous LABEL BYTE
    wide     "The new installed version was verified. Previously running applications or services were restored."
    dw       0
align 16
s_the_installer_exceeded_the_download_size_limit LABEL BYTE
    wide     "The installer exceeded the download size limit."
    dw       0
align 16
s_the_download_redirect_had_no_destination LABEL BYTE
    wide     "The download redirect had no destination."
    dw       0
align 8
s_downloads_plex_tv LABEL BYTE
    wide     "downloads.plex.tv"
    dw       0
align 8
s_githubusercontent_com LABEL BYTE
    wide     ".githubusercontent.com"
    dw       0
align 16
s_the_publisher_redirected_the_download_to_an_uns LABEL BYTE
    wide     "The publisher redirected the download to an unsupported destination."
    dw       0
align 16
s_the_download_exceeded_the_redirect_limit LABEL BYTE
    wide     "The download exceeded the redirect limit."
    dw       0
align 16
s_the_download_could_not_be_read LABEL BYTE
    wide     "The download could not be read."
    dw       0
align 16
s_the_downloaded_installer_did_not_match_the_offi LABEL BYTE
    wide     "The downloaded installer did not match the official checksum. It was not run."
    dw       0
align 16
s_the_plex_installer_did_not_pass_windows_signatu LABEL BYTE
    wide     "The Plex installer did not pass Windows signature verification. It was not run."
    dw       0
align 8
s_plex_inc LABEL BYTE
    wide     "Plex, Inc."
    dw       0
align 8
s_plex_inc_2 LABEL BYTE
    wide     "Plex Inc."
    dw       0
align 8
s_plex_inc_3 LABEL BYTE
    wide     "Plex Inc"
    dw       0
align 16
s_the_installer_signature_was_not_issued_to_the_e LABEL BYTE
    wide     "The installer signature was not issued to the expected Plex publisher. It was not run."
    dw       0
align 16
s_multiple_application_instances_are_running_auto LABEL BYTE
    wide     "Multiple application instances are running. Automatic installation is disabled to preserve their separate sett"
    wide     "ings."
    dw       0
align 16
s_the_running_application_could_not_be_inspected LABEL BYTE
    wide     "The running application could not be inspected."
    dw       0
align 16
s_the_running_application_does_not_match_its_wind LABEL BYTE
    wide     "The running application does not match its Windows installation. Close the separate copy before updating."
    dw       0
align 16
s_the_app_cannot_be_restarted_as_a_standard_user LABEL BYTE
    wide     "The app cannot be restarted as a standard user in this Windows session (error %lu). Close it before updating."
    dw       0
align 16
s_the_app_cannot_be_restarted_as_a_standard_user_2 LABEL BYTE
    wide     "The app cannot be restarted as a standard user in this Windows session. Close it before updating."
    dw       0
align 16
s_the_running_application_s_launch_options_could LABEL BYTE
    wide     "The running application's launch options could not be preserved. Close it before updating."
    dw       0
align 16
s_the_application_s_launch_options_could_not_be_r LABEL BYTE
    wide     "The application's launch options could not be read."
    dw       0
align 8
s_config_file_2 LABEL BYTE
    wide     "--config-file="
    dw       0
align 16
s_the_application_uses_a_relative_configuration_p LABEL BYTE
    wide     "The application uses a relative configuration path. Close it before updating so its settings are not changed b"
    wide     "y a restart."
    dw       0

.code

; providers_init(Providers *providers, HttpSendFn send, void *send_context)
providers_init PROC FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      rsi, r8
    mov      rdi, rdx
    mov      rbx, rcx
    lea      r14, [rcx + 16]
    mov      r8d, 280
    mov      rcx, r14
    xor      edx, edx
    call     fill_bytes
    test     rdi, rdi
    lea      rax, [http_send]
    cmovne   rax, rdi
    mov      qword ptr [rbx], rax
    mov      qword ptr [rbx + 8], rsi
    lea      rax, [s_global_mediacenterupdater_install]
    mov      qword ptr [rbx + 272], rax
    lea      r8, [s_http_127_0_0_1_32400]
    mov      edx, 128
    mov      rcx, r14
    add      rsp, 40
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    jmp      str_copy
providers_init ENDP

; version_compare(const Version *a, const Version *b) -> int
version_compare PROC
    xor      eax, eax
L_test_a_part_i_b_part_i:
    mov      r8d, dword ptr [rdx + 4*rax]
    cmp      dword ptr [rcx + 4*rax], r8d
    jne      L_return
    inc      rax
    cmp      rax, 4
    jne      L_test_a_part_i_b_part_i
    xor      eax, eax
    ret
L_return:
    setge    al
    movzx    eax, al
    lea      eax, [2*rax - 1]
    ret
version_compare ENDP

; providers_prune_downloads(const wchar_t *data_directory)
providers_prune_downloads PROC FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 2248
    .endprolog
    mov      r8, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2240], rax
    lea      r9, [s_downloads]
    lea      rsi, [rsp + 192]
    mov      edx, 1024
    mov      rcx, rsi
    call     path_join
    ; An installer is deleted as soon as it finishes. One that was left behind (the updater closed during an
    ; install, or the installer was still running) goes once it is a day old.
    lea      rdx, [s_exe]
    xor      edi, edi
    mov      rcx, rsi
    xor      r8d, r8d
    mov      r9d, 24
    call     files_prune
    lea      rbx, [s_s_log]
    lea      r14, [rsp + 32]
L_do_app_key:
    mov      ecx, edi
    call     app_key
    mov      edx, 80
    mov      rcx, r14
    mov      r8, rbx
    mov      r9, rax
    call     str_fmt
    mov      rcx, rsi
    mov      rdx, r14
    mov      r8d, 3
    xor      r9d, r9d
    call     files_prune
    inc      edi
    cmp      edi, 5
    jne      L_do_app_key
    mov      rax, qword ptr [rsp + 2240]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 2248
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2240]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
providers_prune_downloads ENDP

; providers_install_ready(Providers *providers, const ProgramSettings *settings, UpdateResult *out) -> bool
providers_install_ready PROC FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 2104
    .endprolog
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2096], rax
    mov      bl, 1
    cmp      byte ptr [rdx + PROGRAM_WAIT], 1
    jne      L_branch
    mov      rsi, r8
    mov      rdi, rdx
    mov      r14, rcx
    lea      rbx, [rsp + 48]
    mov      r8d, 2048
    mov      rcx, rbx
    xor      edx, edx
    call     fill_bytes
    mov      dword ptr [rbx - 4], 2
    call     qword ptr [__imp_GetTickCount64]
    lea      r8, [rax + 30000]
    lea      r9, [rsp + 44]
    mov      rcx, r14
    mov      rdx, rdi
    call     provider_check_usage
    test     eax, eax
    je       L_test_usage_state_usage_idle
    lea      rcx, [rsp + 48]
    mov      dword ptr [rcx - 4], 2
    lea      r8, [s_the_final_activity_check_did_not_finish_in_time]
    mov      edx, 1024
    call     str_copy
L_test_usage_state_usage_idle:
    mov      eax, dword ptr [rsp + 44]
    test     eax, eax
    sete     bl
    je       L_branch
    xor      ecx, ecx
    cmp      eax, 1
    setne    cl
    lea      eax, [rcx + 4*rcx]
    add      eax, 3
    mov      dword ptr [rsi + 4], eax
    lea      r9, [rsp + 48]
    add      rsi, 392
    lea      r8, [s_update_waiting_s]
    mov      edx, 1024
    mov      rcx, rsi
    call     str_fmt
L_branch:
    mov      rax, qword ptr [rsp + 2096]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebx
    add      rsp, 2104
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2096]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
providers_install_ready ENDP

; provider_check_usage(void *context, const ProgramSettings *settings, ULONGLONG deadline,
;                      UsageResult *result) -> CallStatus
provider_check_usage PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 2120
    .endprolog
    mov      rsi, r9
    mov      rbx, r8
    mov      r15, rdx
    mov      r14, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2112], rax
    mov      ecx, dword ptr [rdx]
    call     app_name
    mov      rdi, rax
    xor      ebp, ebp
    lea      rcx, [rsp + 60]
    mov      r8d, 2052
    xor      edx, edx
    call     fill_bytes
    mov      eax, dword ptr [r15]
    lea      ecx, [rax - 2]
    cmp      ecx, 2
    jb       L_case_app_radarr
    test     eax, eax
    je       L_case_app_plex
    cmp      eax, 1
    jne      L_default
    lea      r8, [rsp + 60]
    mov      rcx, r14
    mov      rdx, rsi
    call     check_sabnzbd_usage
    jmp      L_test_ok
L_case_app_radarr:
    lea      r9, [rsp + 60]
    mov      rcx, r14
    mov      rdx, r15
    mov      r8, rsi
    call     check_arr_usage
    test     al, al
    je       L_do_GetTickCount64
    jmp      L_branch
L_case_app_plex:
    lea      r8, [rsp + 60]
    mov      rcx, r14
    mov      rdx, rsi
    call     check_plex_usage
    jmp      L_test_ok
L_default:
    lea      r9, [rsp + 60]
    mov      rcx, r14
    mov      rdx, r15
    mov      r8, rsi
    call     check_pulsarr_usage
L_test_ok:
    test     al, al
    jne      L_next_2
L_do_GetTickCount64:
    ; A refused connection can also mean a wrong port or a temporarily unavailable API.
    mov      eax, dword ptr [rsp + 60]
    cmp      eax, 2
    jne      L_next
    call     qword ptr [__imp_GetTickCount64]
    mov      ebp, 2
    cmp      rax, rbx
    jae      L_branch
    mov      eax, dword ptr [rsp + 60]
L_next:
    cmp      eax, 1
    sete     cl
    cmp      eax, 4
    sete     al
    or       al, cl
    lea      rax, [rsp + 64]
    lea      rcx, [s_empty]
    cmove    rax, rcx
    lea      rdx, [s_space]
    cmove    rdx, rcx
    mov      qword ptr [rsp + 40], rax
    mov      qword ptr [rsp + 32], rdx
    lea      r8, [s_could_not_check_whether_s_is_in_use_so_the_upda]
    mov      rcx, rsi
    mov      edx, 2
    mov      r9, rdi
    call     usage_set
L_next_2:
    xor      ebp, ebp
L_branch:
    mov      rax, qword ptr [rsp + 2112]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebp
    add      rsp, 2120
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2112]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
provider_check_usage ENDP

; providers_finish_service(const wchar_t *name, bool restore, bool installer_running, bool has_result,
; UpdateResult *out, const Err *err, bool (*ensure_running)(const wchar_t *)) -> bool
providers_finish_service PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 2096
    .endprolog
    mov      ebx, r9d
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2088], rax
    xor      dl, 1
    or       dl, r8b
    jne      L_branch
    mov      rsi, rcx
    call     qword ptr [rsp + 2176]
    test     al, al
    jne      L_branch
    mov      rdi, qword ptr [rsp + 2160]
    test     bl, bl
    je       L_do_failure_message
    cmp      dword ptr [rdi + 4], 5
    lea      rax, [rdi + 392]
    lea      r8, [s_the_new_version_was_verified]
    cmovne   r8, rax
    jmp      L_do_str_copy
L_do_failure_message:
    mov      rcx, qword ptr [rsp + 2168]
    call     failure_message
    mov      r8, rax
L_do_str_copy:
    lea      rbx, [rsp + 40]
    mov      edx, 1024
    mov      rcx, rbx
    call     str_copy
    mov      dword ptr [rdi + 4], 8
    add      rdi, 392
    mov      qword ptr [rsp + 32], rbx
    lea      r8, [s_the_s_service_could_not_be_restarted_check_wind]
    mov      edx, 1024
    mov      rcx, rdi
    mov      r9, rsi
    call     str_fmt
    mov      bl, 1
L_branch:
    mov      rax, qword ptr [rsp + 2088]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebx
    add      rsp, 2096
    pop      rbx
    pop      rdi
    pop      rsi
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2088]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
providers_finish_service ENDP

; failure_message(const Err *err) -> const wchar_t *
failure_message PROC PRIVATE
    mov      rax, rcx
    mov      ecx, dword ptr [rcx]
    dec      ecx
    cmp      ecx, 4
    ja       L_return_5
    lea      rdx, [failure_message_dispatch]
    movsxd   rcx, dword ptr [rdx + 4*rcx]
    add      rcx, rdx
    jmp      rcx
L_return:
    lea      rax, [s_the_update_service_could_not_be_reached_check_t]
    ret
L_return_2:
    lea      rax, [s_windows_denied_access_check_the_application_ins]
    ret
L_return_3:
    add      rax, 4
    ret
L_return_4:
    lea      rax, [s_the_update_service_timed_out_the_next_check_can]
    ret
L_return_5:
    lea      rax, [s_the_update_could_not_be_completed_safely_check]
    ret
    align 4
failure_message_dispatch LABEL DWORD
    dd       L_return_3-failure_message_dispatch
    dd       L_return_4-failure_message_dispatch
    dd       L_return-failure_message_dispatch
    dd       L_return-failure_message_dispatch
    dd       L_return_2-failure_message_dispatch
failure_message ENDP

; count_plex_sessions(const JsonValue *root, int *count) -> bool
count_plex_sessions PROC FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 32
    .endprolog
    mov      rsi, rdx
    lea      rdx, [s_mediacontainer]
    call     json_get
    test     rax, rax
    je       L_next
    mov      rbx, rax
    cmp      dword ptr [rax], 6
    jne      L_next
    lea      rdx, [s_metadata]
    mov      rcx, rbx
    call     json_get
    mov      rdi, rax
    test     rax, rax
    je       L_do_json_get
    cmp      dword ptr [rdi], 5
    jne      L_next
    lea      rdx, [s_size]
    mov      rcx, rbx
    call     json_get
    test     rax, rax
    jne      L_do_json_int
    mov      edx, dword ptr [rdi + 40]
    jmp      L_test_items_size_items_count_c
L_do_json_get:
    lea      rdx, [s_size]
    mov      rcx, rbx
    call     json_get
    test     rax, rax
    je       L_next
L_do_json_int:
    mov      rcx, rax
    mov      rdx, rsi
    call     json_int
    test     al, al
    je       L_next
    test     rdi, rdi
    sete     dl
    mov      ecx, dword ptr [rsi]
    test     ecx, ecx
    setns    al
    sets     r8b
    or       r8b, dl
    jne      L_return
    mov      edx, dword ptr [rdi + 40]
    mov      al, 1
    cmp      edx, ecx
    jle      L_return
L_test_items_size_items_count_c:
    mov      dword ptr [rsi], edx
    mov      al, 1
    jmp      L_return
L_next:
    xor      eax, eax
L_return:
    add      rsp, 32
    pop      rbx
    pop      rdi
    pop      rsi
    ret
count_plex_sessions ENDP

; read_sabnzbd_config(const wchar_t *ini, SabnzbdConfig *out)
read_sabnzbd_config PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 16232
    .endprolog
    mov      rsi, rdx
    mov      r14, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 16224], rax
    lea      rcx, [rsp + 3024]
    mov      r8d, 13200
    xor      edx, edx
    call     fill_bytes
    cmp      word ptr [r14], 0
    je       L_next
    mov      qword ptr [rsp + 48], rsi
    xor      edi, edi
    lea      r15, [rsp + 568]
    lea      rbx, [read_sabnzbd_config_names]
L_do_wide_find:
    mov      r13, r14
    mov      rcx, r14
    mov      dx, 10
    call     wide_find
    mov      rbp, rax
    mov      rsi, rax
    test     rax, rax
    jne      L_set_p
    mov      rcx, r13
    call     wide_length
    lea      rsi, [2*rax]
    add      rsi, r13
L_set_p:
    lea      r14, [rbp + 2]
    test     rbp, rbp
    cmove    r14, rsi
L_do_wide_class:
    cmp      r13, rsi
    jae      L_loop_end_start_iswspace_end_1
    movzx    ecx, word ptr [r13]
    mov      dx, 8
    call     wide_class
    test     eax, eax
    je       L_loop_end_start_iswspace_end_1
    add      r13, 2
    jmp      L_do_wide_class
L_loop_end_start_iswspace_end_1:
    mov      rcx, rsi
    sub      rcx, r13
L_do_wide_class_2:
    mov      r12, rsi
    mov      rbp, rcx
    cmp      rsi, r13
    jbe      L_test_start_end_start_l
    lea      rsi, [r12 - 2]
    movzx    ecx, word ptr [r12 - 2]
    mov      dx, 8
    call     wide_class
    lea      rcx, [rbp - 2]
    test     eax, eax
    jne      L_do_wide_class_2
L_test_start_end_start_l:
    cmp      r12, r13
    je       L_loop_const_wchar_t_p_ini_p_2
    movzx    eax, word ptr [r13]
    cmp      eax, 35
    je       L_loop_const_wchar_t_p_ini_p_2
    cmp      eax, 91
    jne      L_test_in_misc
    cmp      rbp, 12
    jne      L_loop_const_wchar_t_p_ini_p
    mov      dword ptr [rsp + 32], 1
    mov      rcx, r13
    mov      edx, 6
    lea      r8, [s_misc]
    mov      r9d, 6
    call     qword ptr [__imp_CompareStringOrdinal]
    cmp      eax, 2
    sete     dil
    jmp      L_loop_const_wchar_t_p_ini_p_2
L_test_in_misc:
    test     dil, 1
    je       L_loop_const_wchar_t_p_ini_p
    sar      rbp, 1
    mov      eax, 1227
    cmp      rbp, rax
    cmovae   rbp, rax
    add      ebp, ebp
    mov      rcx, r15
    mov      rdx, r13
    mov      r8, rbp
    call     copy_bytes
    mov      word ptr [rsp + rbp + 568], 0
    mov      rcx, r15
    mov      dx, 61
    call     wide_find
    mov      r13, rax
    cmp      rax, r15
    sete     al
    mov      dil, 1
    test     r13, r13
    je       L_loop_const_wchar_t_p_ini_p_2
    test     al, al
    jne      L_loop_const_wchar_t_p_ini_p_2
    mov      word ptr [r13], 0
    mov      rcx, r15
    call     str_trim
    add      r13, 2
    mov      rcx, r13
    call     str_trim
    mov      rcx, r13
    lea      rdx, [s_quote]
    call     str_trim_chars
    xor      r12d, r12d
    lea      rbp, [rsp + 3024]
L_do_str_ieq:
    mov      rdx, qword ptr [r12 + rbx]
    mov      rcx, r15
    call     str_ieq
    test     al, al
    jne      L_do_str_copy
    add      rbp, 2200
    add      r12, 8
    cmp      r12, 48
    jne      L_do_str_ieq
    jmp      L_loop_const_wchar_t_p_ini_p_2
L_loop_const_wchar_t_p_ini_p:
    xor      edi, edi
L_loop_const_wchar_t_p_ini_p_2:
    cmp      word ptr [r14], 0
    je       L_branch
    jmp      L_do_wide_find
L_do_str_copy:
    mov      edx, KEY_CHARS
    mov      rcx, rbp
    mov      r8, r13
    call     str_copy
    jmp      L_loop_const_wchar_t_p_ini_p_2
L_branch:
    lea      rax, [rsp + 3024]
    cmp      word ptr [rax], 0
    lea      rdi, [s_127_0_0_1]
    cmovne   rdi, rax
    mov      rsi, qword ptr [rsp + 48]
    jmp      L_do_fill_bytes
L_next:
    lea      rdi, [s_127_0_0_1]
L_do_fill_bytes:
    lea      rcx, [rsp + 568]
    mov      r8d, 2456
    xor      edx, edx
    call     fill_bytes
    mov      r8d, 3232
    mov      rcx, rsi
    xor      edx, edx
    call     fill_bytes
    mov      edx, 256
    mov      rcx, rsi
    mov      r8, rdi
    call     str_copy
    lea      rdx, [s_0_0_0_0]
    mov      rcx, rsi
    call     wide_compare
    test     eax, eax
    je       L_do_str_copy_2
    lea      rdx, [s_punctuation]
    mov      rcx, rsi
    call     wide_compare
    test     eax, eax
    je       L_do_str_copy_2
    lea      rdx, [s_punctuation_2]
    mov      rcx, rsi
    call     wide_compare
    test     eax, eax
    je       L_do_str_copy_2
    lea      rdx, [s_localhost]
    mov      rcx, rsi
    call     wide_compare
    test     eax, eax
    jne      L_do_wide_compare
L_do_str_copy_2:
    lea      r8, [s_127_0_0_1]
    mov      edx, 256
    mov      rcx, rsi
    call     str_copy
L_do_wide_compare:
    ; With HTTPS on and no separate HTTPS port, the main port serves HTTPS only.
    lea      rdi, [rsp + 5224]
    lea      rdx, [s_1]
    mov      rcx, rdi
    call     wide_compare
    test     eax, eax
    sete     al
    cmp      word ptr [rdi + 2200], 0
    sete     cl
    and      cl, al
    mov      byte ptr [rsi + 516], cl
    movzx    ecx, word ptr [rdi + 4400]
    lea      eax, [rcx - 48]
    cmp      ax, 9
    ja       L_next_2
    xor      eax, eax
    lea      rdx, [rsp + 9626]
    mov      r8d, ecx
L_loop_is_digit_p:
    lea      eax, [rax + 4*rax]
    movzx    r8d, r8w
    lea      eax, [r8 + 2*rax]
    add      eax, -48
    movzx    r8d, word ptr [rdx]
    mov      r9d, r8d
    add      r9d, -48
    cmp      r9w, 10
    jae      L_test_p_values_3_0_out_port_1
    add      rdx, 2
    cmp      eax, 65535
    jle      L_loop_is_digit_p
    mov      dword ptr [rsi + 512], eax
    jmp      L_next_2
L_test_p_values_3_0_out_port_1:
    test     r8w, r8w
    jne      L_next_2
    test     cx, cx
    je       L_next_2
    lea      ecx, [rax - 65536]
    cmp      ecx, -65535
    jae      L_do_str_copy_3
L_next_2:
    mov      eax, 8080
L_do_str_copy_3:
    mov      dword ptr [rsi + 512], eax
    lea      rax, [rsp + 11824]
    cmp      word ptr [rax], 0
    lea      r8, [s_sabnzbd]
    cmovne   r8, rax
    lea      rdi, [rsp + 56]
    mov      edx, 256
    mov      rcx, rdi
    call     str_copy
    lea      rdx, [s_slash]
    mov      rcx, rdi
    call     str_trim_chars
    lea      rcx, [rsi + 518]
    lea      r8, [s_s]
    mov      edx, 256
    mov      r9, rdi
    call     str_fmt
    lea      r8, [rsp + 14024]
    add      rsi, 1030
    mov      edx, KEY_CHARS
    mov      rcx, rsi
    call     str_copy
    mov      rax, qword ptr [rsp + 16224]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 16232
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
    mov      rcx, qword ptr [rsp + 16224]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
read_sabnzbd_config ENDP

; read_pulsarr_address(const wchar_t *data_directory, int *port, wchar_t *base_path, size_t cap)
read_pulsarr_address PROC FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 920
    .endprolog
    mov      qword ptr [rsp + 40], r9
    mov      rdi, r8
    mov      rbx, rdx
    mov      r14, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 912], rax
    ; listenPort is what the server binds to; port is the public port and the usual fallback.
    xorps    xmm0, xmm0
    lea      r13, [rsp + 784]
    movaps   xmmword ptr [r13 + 112], xmm0
    movaps   xmmword ptr [r13 + 96], xmm0
    movaps   xmmword ptr [r13 + 80], xmm0
    movaps   xmmword ptr [r13 + 64], xmm0
    movaps   xmmword ptr [r13 + 48], xmm0
    movaps   xmmword ptr [r13 + 32], xmm0
    movaps   xmmword ptr [r13 + 16], xmm0
    movaps   xmmword ptr [r13], xmm0
    lea      rbp, [rsp + 656]
    movaps   xmmword ptr [rbp + 112], xmm0
    movaps   xmmword ptr [rbp + 96], xmm0
    movaps   xmmword ptr [rbp + 80], xmm0
    movaps   xmmword ptr [rbp + 64], xmm0
    movaps   xmmword ptr [rbp + 48], xmm0
    movaps   xmmword ptr [rbp + 32], xmm0
    movaps   xmmword ptr [rbp + 16], xmm0
    movaps   xmmword ptr [rbp], xmm0
    xor      esi, esi
    lea      r15, [rsp + 144]
    mov      r8d, 512
    mov      rcx, r15
    xor      edx, edx
    call     fill_bytes
    lea      rax, [s_listenport]
    lea      r12, [rsp + 80]
    mov      qword ptr [r12 - 32], rax
    mov      qword ptr [r12 - 24], r13
    mov      eax, 64
    mov      qword ptr [r12 - 16], rax
    mov      qword ptr [r12 - 8], rsi
    lea      rcx, [s_port]
    mov      qword ptr [r12], rcx
    mov      qword ptr [r12 + 8], rbp
    mov      qword ptr [r12 + 16], rax
    mov      qword ptr [r12 + 24], rsi
    lea      rax, [s_basepath]
    mov      qword ptr [r12 + 32], rax
    mov      qword ptr [r12 + 40], r15
    mov      qword ptr [r12 + 48], 256
    mov      qword ptr [r12 + 56], rsi
    lea      r15, [rsp + 48]
    mov      r8d, 3
    mov      rcx, r14
    mov      rdx, r15
    xor      r9d, r9d
    call     pulsarr_env_values
    mov      dword ptr [rbx], 3003
    mov      al, 1
L_test_env_i_found_env_i_value:
    cmp      byte ptr [r15 + 24], 1
    jne      L_loop_int_i_0_i_2_i
    mov      rcx, qword ptr [r15 + 8]
    movzx    edx, word ptr [rcx]
    lea      r8d, [rdx - 48]
    cmp      r8w, 9
    ja       L_loop_int_i_0_i_2_i
    add      rcx, 2
    xor      r8d, r8d
L_loop_is_digit_p:
    lea      r8d, [r8 + 4*r8]
    movzx    edx, dx
    lea      r8d, [rdx + 2*r8]
    add      r8d, -48
    movzx    edx, word ptr [rcx]
    mov      r9d, edx
    add      r9d, -48
    cmp      r9w, 9
    ja       L_test_p_parsed_0_parsed_65536
    add      rcx, 2
    cmp      r8d, 65536
    jl       L_loop_is_digit_p
L_test_p_parsed_0_parsed_65536:
    test     dx, dx
    jne      L_loop_int_i_0_i_2_i
    lea      ecx, [r8 - 65536]
    cmp      ecx, -65535
    jae      L_next
L_loop_int_i_0_i_2_i:
    mov      r15, r12
    test     al, 1
    mov      eax, 0
    jne      L_test_env_i_found_env_i_value
    jmp      L_do_str_trim_chars
L_next:
    mov      dword ptr [rbx], r8d
L_do_str_trim_chars:
    mov      word ptr [rdi], 0
    cmp      byte ptr [rsp + 136], 1
    jne      L_branch
    cmp      word ptr [rsp + 144], 0
    je       L_branch
    lea      rdx, [s_slash]
    lea      rbx, [rsp + 144]
    mov      rcx, rbx
    call     str_trim_chars
    lea      r8, [s_s]
    mov      rcx, rdi
    mov      rdx, qword ptr [rsp + 40]
    mov      r9, rbx
    call     str_fmt
L_branch:
    mov      rax, qword ptr [rsp + 912]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 920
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
    mov      rcx, qword ptr [rsp + 912]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
read_pulsarr_address ENDP

; providers_interface(Providers *providers) -> UpdateProvider
providers_interface PROC
    mov      rax, rcx
    mov      qword ptr [rcx], rdx
    lea      rcx, [provider_check]
    mov      qword ptr [rax + 8], rcx
    lea      rcx, [provider_install]
    mov      qword ptr [rax + 16], rcx
    lea      rcx, [provider_check_usage]
    mov      qword ptr [rax + 24], rcx
    ret
providers_interface ENDP

; provider_check(void *context, const ProgramSettings *settings, ULONGLONG deadline, UpdateResult *result) ->
; CallStatus
provider_check PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 2112
    .endprolog
    mov      rsi, r9
    mov      r14, r8
    mov      rdi, rdx
    mov      r15, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2104], rax
    xor      ebx, ebx
    lea      rcx, [rsp + 52]
    mov      r8d, 2052
    xor      edx, edx
    call     fill_bytes
    mov      edx, dword ptr [rdi]
    mov      eax, edx
    and      eax, -2
    lea      r9, [rsp + 52]
    mov      rcx, r15
    cmp      eax, 2
    jne      L_do_check_installer
    mov      rdx, rdi
    mov      r8, rsi
    call     check_arr
    jmp      L_do_GetTickCount64
L_do_check_installer:
    mov      r8, rsi
    call     check_installer
L_do_GetTickCount64:
    test     al, al
    jne      L_branch
    cmp      dword ptr [rsp + 52], 2
    jne      L_do_failure_message
    call     qword ptr [__imp_GetTickCount64]
    mov      ebx, 2
    cmp      rax, r14
    jae      L_branch
L_do_failure_message:
    mov      edi, dword ptr [rdi]
    lea      rcx, [rsp + 52]
    call     failure_message
    mov      qword ptr [rsp + 40], rax
    lea      r9, [s_empty]
    mov      qword ptr [rsp + 32], r9
    mov      rcx, rsi
    mov      edx, edi
    mov      r8d, 8
    call     result_set
    xor      ebx, ebx
L_branch:
    mov      rax, qword ptr [rsp + 2104]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebx
    add      rsp, 2112
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2104]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
provider_check ENDP

; provider_install(void *context, const ProgramSettings *settings, const UpdateResult *update, ULONGLONG
; deadline, UpdateResult *result) -> CallStatus
provider_install PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 2120
    .endprolog
    mov      r12, r9
    mov      rbx, r8
    mov      r15, rdx
    mov      r13, rcx
    mov      rsi, qword ptr [rsp + 2224]
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2112], rax
    call     app_is_development
    test     al, al
    je       L_do_installer_lock
    mov      r8d, RESULT_BYTES
    mov      rcx, rsi
    mov      rdx, rbx
    call     copy_bytes
    mov      dword ptr [rsi + 4], 7
    add      rsi, 392
    lea      r8, [s_development_copies_only_check_for_updates_use_t]
    jmp      L_do_str_copy
L_do_installer_lock:
    mov      rcx, qword ptr [r13 + 272]
    call     installer_lock
    test     rax, rax
    je       L_do_copy_bytes
    mov      qword ptr [rsp + 48], rax
    lea      rdi, [rsp + 60]
    mov      r8d, 2052
    mov      rcx, rdi
    xor      edx, edx
    call     fill_bytes
    mov      ecx, RESULT_BYTES
    call     xalloc
    mov      r14, rax
    ; Recheck immediately before changing an application. Never trust a stale result or URL.
    mov      rcx, r13
    mov      rdx, r15
    mov      r8, r12
    mov      r9, rax
    call     provider_check
    mov      ebp, eax
    test     eax, eax
    jne      L_do_xfree
    cmp      dword ptr [r14 + 4], 3
    jne      L_do_copy_bytes_2
    mov      eax, dword ptr [r15]
    and      eax, -2
    cmp      eax, 2
    jne      L_do_is_administrator
    mov      r8d, RESULT_BYTES
    mov      rcx, rsi
    mov      rdx, r14
    call     copy_bytes
    mov      rcx, r13
    mov      rdx, r15
    mov      r8, rsi
    call     providers_install_ready
    xor      ebp, ebp
    test     al, al
    je       L_do_xfree
    mov      qword ptr [rsp + 40], rdi
    mov      qword ptr [rsp + 32], rsi
    mov      rcx, r13
    mov      rdx, r15
    mov      r8, r14
    mov      r9, r12
    call     install_arr
    jmp      L_do_GetTickCount64
L_do_copy_bytes:
    mov      r8d, RESULT_BYTES
    mov      rcx, rsi
    mov      rdx, rbx
    call     copy_bytes
    mov      dword ptr [rsi + 4], 3
    add      rsi, 392
    lea      r8, [s_update_waiting_another_installation_may_still_b]
L_do_str_copy:
    mov      edx, 1024
    mov      rcx, rsi
    call     str_copy
    xor      ebp, ebp
    jmp      L_branch
L_do_copy_bytes_2:
    mov      r8d, RESULT_BYTES
    mov      rcx, rsi
    mov      rdx, r14
    call     copy_bytes
    jmp      L_next
L_do_is_administrator:
    call     is_administrator
    test     al, al
    je       L_do_copy_bytes_3
    mov      qword ptr [rsp + 40], rdi
    mov      rax, qword ptr [rsp + 48]
    mov      qword ptr [rsp + 32], rax
    mov      rcx, r13
    mov      rdx, r15
    mov      r8, r14
    mov      r9, rsi
    call     install_windows
    xor      ebp, ebp
L_do_GetTickCount64:
    test     al, al
    jne      L_do_xfree
    cmp      dword ptr [rsp + 60], 2
    jne      L_do_failure
    call     qword ptr [__imp_GetTickCount64]
    mov      ebp, 2
    cmp      rax, r12
    jae      L_do_xfree
L_do_failure:
    mov      ecx, dword ptr [r15]
    lea      rdx, [rsp + 60]
    mov      r8, rsi
    call     failure
    lea      r8, [rbx + 8]
    lea      rcx, [rsi + 8]
    mov      edx, 96
    call     str_copy
    mov      eax, 200
    add      rbx, rax
    add      rsi, rax
    mov      edx, 96
    mov      rcx, rsi
    mov      r8, rbx
    jmp      L_do_str_copy_2
L_do_copy_bytes_3:
    mov      r8d, RESULT_BYTES
    mov      rcx, rsi
    mov      rdx, r14
    call     copy_bytes
    mov      dword ptr [rsi + 4], 7
    add      rsi, 392
    lea      r8, [s_restart_media_center_updater_as_administrator_t]
    mov      edx, 1024
    mov      rcx, rsi
L_do_str_copy_2:
    call     str_copy
L_next:
    xor      ebp, ebp
L_do_xfree:
    mov      rcx, r14
    call     xfree
    mov      rcx, qword ptr [rsp + 48]
    call     qword ptr [__imp_CloseHandle]
L_branch:
    mov      rax, qword ptr [rsp + 2112]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebp
    add      rsp, 2120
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
    mov      rcx, qword ptr [rsp + 2112]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
provider_install ENDP

; check_plex_usage(Providers *providers, UsageResult *out, Err *err) -> bool
check_plex_usage PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 8296
    .endprolog
    mov      rdi, r8
    mov      rsi, rdx
    mov      rbx, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 8288], rax
    lea      r12, [rsp + 6752]
    mov      r8d, 1024
    mov      rcx, r12
    xor      edx, edx
    call     fill_bytes
    lea      rdx, [k_check_plex_usage_headers]
    lea      r14, [rsp + 5472]
    mov      r8d, 1280
    mov      rcx, r14
    call     copy_bytes
    lea      rcx, [rsp + 4352]
    mov      r8d, 1120
    xor      edx, edx
    call     fill_bytes
    xorps    xmm0, xmm0
    movaps   xmmword ptr [rsp + 128], xmm0
    movaps   xmmword ptr [rsp + 112], xmm0
    movaps   xmmword ptr [rsp + 96], xmm0
    movaps   xmmword ptr [rsp + 80], xmm0
    movaps   xmmword ptr [rsp + 64], xmm0
    lea      rcx, [rsp + 152]
    mov      r8d, 4200
    xor      edx, edx
    call     fill_bytes
    lea      r9, [rbx + 16]
    lea      r8, [s_sstatus_sessions]
    lea      r15, [rsp + 7776]
    mov      edx, 256
    mov      rcx, r15
    call     str_fmt
    ; Plex keeps its server token in the registry of the Windows account it runs under.
    mov      qword ptr [rsp + 32], r12
    mov      qword ptr [rsp + 40], 512
    lea      rdx, [s_software_plex_inc_plex_media_server]
    lea      r9, [s_plexonlinetoken]
    mov      rcx, -2147483647
    xor      r8d, r8d
    call     reg_read_string
    test     al, al
    je       L_set_request_url
    cmp      word ptr [rsp + 6752], 0
    je       L_set_request_url
    mov      qword ptr [rsp + 32], rdi
    lea      r8, [s_x_plex_token]
    lea      rcx, [rsp + 4352]
    lea      r9, [rsp + 6752]
    mov      edx, 560
    call     header_line
    test     al, al
    je       L_next
    lea      rcx, [rsp + 5472]
    lea      r8, [rsp + 4352]
    mov      edx, 640
    call     str_cat
L_set_request_url:
    lea      rdx, [rsp + 64]
    mov      qword ptr [rdx + 8], r15
    mov      qword ptr [rdx + 16], r14
    mov      dword ptr [rdx + 40], 30000
    mov      rcx, qword ptr [rbx + 8]
    lea      r8, [rsp + 152]
    call     qword ptr [rbx]
    mov      ecx, eax
    mov      rdx, rdi
    call     http_check
    test     al, al
    je       L_next
    mov      dword ptr [rsp + 60], 0
    mov      ecx, dword ptr [rsp + 152]
    mov      eax, ecx
    and      eax, -3
    cmp      eax, 401
    jne      L_do_require_success
    lea      r8, [s_plex_did_not_allow_the_check_make_sure_plex_med]
    mov      rcx, rdi
    mov      edx, 1
    call     err_set
    jmp      L_do_json_parse_utf8
L_do_require_success:
    mov      rdx, rdi
    call     require_success
L_do_json_parse_utf8:
    test     al, al
    je       L_do_http_response_free
    mov      rcx, qword ptr [rsp + 4328]
    mov      rdx, qword ptr [rsp + 4336]
    call     json_parse_utf8
    mov      rbx, rax
    test     rax, rax
    je       L_test_body
    mov      rcx, qword ptr [rbx]
    lea      rdx, [rsp + 60]
    call     count_plex_sessions
    test     al, al
    je       L_test_count_plex_sessions_body
    mov      rcx, rbx
    call     json_free
    lea      rcx, [rsp + 152]
    call     http_response_free
    jmp      L_test_streams_1
L_do_http_response_free:
    lea      rcx, [rsp + 152]
    call     http_response_free
    jmp      L_next
L_test_body:
    lea      r8, [s_the_response_was_not_understood]
    mov      rcx, rdi
    mov      edx, 6
    jmp      L_do_err_set
L_test_count_plex_sessions_body:
    lea      r8, [s_plex_returned_an_unexpected_response]
    mov      rcx, rdi
    mov      edx, 1
L_do_err_set:
    call     err_set
    mov      edi, eax
    mov      rcx, rbx
    call     json_free
    lea      rcx, [rsp + 152]
    call     http_response_free
    test     dil, dil
    je       L_next
L_test_streams_1:
    mov      r9d, dword ptr [rsp + 60]
    cmp      r9d, 1
    jne      L_do_usage_set
    lea      r8, [s_plex_is_streaming_1_item]
    mov      rcx, rsi
    mov      edx, 1
    jmp      L_do_usage_set_2
L_next:
    xor      esi, esi
L_do_fill_bytes:
    lea      rcx, [rsp + 6752]
    mov      r8d, 1024
    xor      edx, edx
    call     fill_bytes
    lea      rcx, [rsp + 4352]
    mov      r8d, 1120
    xor      edx, edx
    call     fill_bytes
    lea      rcx, [rsp + 5472]
    mov      r8d, 1280
    xor      edx, edx
    call     fill_bytes
    mov      rax, qword ptr [rsp + 8288]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, esi
    add      rsp, 8296
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r12
    pop      r14
    pop      r15
    ret
L_do_usage_set:
    jl       L_next_2
    lea      r8, [s_plex_is_streaming_d_items]
    mov      rcx, rsi
    mov      edx, 1
    call     usage_set
    jmp      L_branch
L_next_2:
    lea      r8, [s_plex_has_no_active_streams]
    mov      rcx, rsi
    xor      edx, edx
L_do_usage_set_2:
    call     usage_set
L_branch:
    mov      sil, 1
    jmp      L_do_fill_bytes
L_cookie_error:
    mov      rcx, qword ptr [rsp + 8288]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
check_plex_usage ENDP

; check_sabnzbd_usage(Providers *providers, UsageResult *out, Err *err) -> bool
check_sabnzbd_usage PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 6328
    .endprolog
    mov      rbx, r8
    mov      r14, rdx
    mov      r12, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 6320], rax
    mov      r8, qword ptr [rcx + 280]
    lea      rcx, [rsp + 4272]
    test     r8, r8
    je       L_do_find_sabnzbd_config
    mov      edx, 1024
    call     str_copy
    jmp      L_do_file_read_all
L_do_find_sabnzbd_config:
    call     find_sabnzbd_config
L_do_file_read_all:
    lea      rcx, [rsp + 4272]
    lea      r8, [rsp + 96]
    lea      r9, [rsp + 88]
    mov      edx, 16777216
    call     file_read_all
    test     eax, eax
    je       L_do_xalloc
    cmp      eax, 1
    jne      L_test_read_fr_ok
    lea      r8, [s_sabnzbd_s_settings_file_sabnzbd_ini_was_not_fou]
    mov      rcx, rbx
    mov      edx, 1
    jmp      L_do_err_set
L_do_xalloc:
    mov      ecx, 3232
    call     xalloc
    mov      rsi, rax
    mov      edx, dword ptr [rsp + 88]
    mov      rcx, qword ptr [rsp + 96]
    call     utf8_to_wide
    mov      rdi, rax
    mov      rcx, qword ptr [rsp + 96]
    call     xfree
    mov      rcx, rdi
    mov      rdx, rsi
    call     read_sabnzbd_config
    mov      rcx, rdi
    call     wide_length
    lea      r8, [rax + rax]
    mov      rcx, rdi
    xor      edx, edx
    call     fill_bytes
    mov      rcx, rdi
    call     xfree
    cmp      word ptr [rsi + 1030], 0
    je       L_do_err_set_2
    lea      rdx, [s_queue]
    lea      rdi, [rsp + 104]
    mov      rcx, rsi
    mov      r8, rdi
    call     sabnzbd_api
    mov      qword ptr [rsp + 32], rbx
    xor      r15d, r15d
    lea      rbp, [rsp + 80]
    mov      rcx, r12
    mov      rdx, rdi
    xor      r8d, r8d
    mov      r9, rbp
    call     get_json
    xor      r13d, r13d
    mov      rdi, qword ptr [rbp]
    test     al, al
    je       L_do_json_free
    mov      rcx, qword ptr [rdi]
    lea      rdx, [s_queue]
    call     json_get
    test     rax, rax
    je       L_next
    mov      r15, rax
    cmp      dword ptr [rax], 6
    jne      L_next
    lea      r13, [rsp + 68]
    mov      dword ptr [r13], 0
    lea      rdx, [s_noofslots_total]
    mov      rcx, r15
    call     json_get
    mov      rcx, rax
    mov      rdx, r13
    call     json_int
    test     al, al
    jne      L_do_json_is_true
    lea      rdx, [s_noofslots]
    mov      rcx, r15
    call     json_get
    lea      rdx, [rsp + 68]
    mov      rcx, rax
    call     json_int
    test     al, al
    je       L_branch_2
L_do_json_is_true:
    cmp      dword ptr [rsp + 68], 0
    js       L_branch_2
    lea      rdx, [s_paused]
    mov      rcx, r15
    call     json_is_true
    mov      r9d, dword ptr [rsp + 68]
    test     r9d, r9d
    setle    cl
    or       cl, al
    je       L_do_usage_set
    lea      rdx, [s_history]
    lea      r15, [rsp + 104]
    mov      rcx, rsi
    mov      r8, r15
    call     sabnzbd_api
    mov      qword ptr [rsp + 32], rbx
    xor      r13d, r13d
    lea      rbp, [rsp + 72]
    mov      rcx, r12
    mov      rdx, r15
    xor      r8d, r8d
    mov      r9, rbp
    call     get_json
    mov      r15, qword ptr [rbp]
    test     al, al
    je       L_do_json_free
    mov      rcx, qword ptr [r15]
    lea      rdx, [s_history]
    call     json_get
    test     rax, rax
    je       L_branch_3
    cmp      dword ptr [rax], 6
    jne      L_branch_3
    lea      rdx, [s_slots]
    mov      rcx, rax
    call     json_get
    test     rax, rax
    je       L_next_3
    cmp      dword ptr [rax], 5
    jne      L_next_3
    mov      r12, qword ptr [rax + 24]
    test     r12, r12
    je       L_next_5
    xor      eax, eax
    lea      r13, [check_sabnzbd_usage_busy_history]
L_do_json_string:
    mov      qword ptr [rsp + 56], rax
    mov      rcx, r12
    lea      rdx, [s_status]
    call     json_string
    cmp      word ptr [rax], 0
    je       L_test_status_0
    mov      rbp, rax
    mov      qword ptr [rsp + 48], r12
    xor      r12d, r12d
L_do_str_ieq:
    mov      rdx, qword ptr [r12 + r13]
    mov      rcx, rbp
    call     str_ieq
    test     al, al
    jne      L_test_in_list_status_busy_hist
    cmp      r12, 56
    lea      r12, [r12 + 8]
    jne      L_do_str_ieq
L_test_in_list_status_busy_hist:
    movzx    eax, al
    mov      rcx, qword ptr [rsp + 56]
    add      ecx, eax
    mov      rax, rcx
    mov      r12, qword ptr [rsp + 48]
    mov      r12, qword ptr [r12 + 32]
    test     r12, r12
    jne      L_do_json_string
    test     eax, eax
    jle      L_next_5
    lea      r8, [s_sabnzbd_is_checking_or_unpacking_a_finished_dow]
    mov      rcx, r14
    mov      edx, 1
    jmp      L_do_usage_set_3
L_test_read_fr_ok:
    lea      r8, [s_sabnzbd_s_settings_file_could_not_be_read]
    mov      rcx, rbx
    mov      edx, 6
L_do_err_set:
    call     err_set
    mov      r13d, eax
    jmp      L_branch
L_do_err_set_2:
    lea      r8, [s_sabnzbd_s_settings_file_has_no_api_key]
    mov      rcx, rbx
    mov      edx, 1
    call     err_set
    xor      r15d, r15d
    xor      edi, edi
    jmp      L_next_2
L_next:
    lea      r8, [s_the_response_was_not_understood]
    mov      rcx, rbx
    mov      edx, 6
L_do_err_set_3:
    call     err_set
    xor      r15d, r15d
L_next_2:
    xor      r13d, r13d
L_do_json_free:
    mov      rcx, rdi
    call     json_free
    mov      rcx, r15
    call     json_free
    mov      r8d, 3232
    mov      rcx, rsi
    xor      edx, edx
    call     fill_bytes
    lea      rcx, [rsp + 104]
    mov      r8d, 4168
    xor      edx, edx
    call     fill_bytes
    mov      rcx, rsi
    call     xfree
L_branch:
    mov      rax, qword ptr [rsp + 6320]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, r13d
    add      rsp, 6328
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_branch_2:
    lea      r8, [s_sabnzbd_did_not_report_a_valid_queue_size]
    mov      rcx, rbx
    mov      edx, 1
    jmp      L_do_err_set_3
L_do_usage_set:
    cmp      r9d, 1
    jne      L_do_usage_set_2
    lea      r8, [s_sabnzbd_is_downloading_1_item]
    mov      rcx, r14
    mov      edx, 1
    call     usage_set
    jmp      L_test_slots_1
L_do_usage_set_2:
    lea      r8, [s_sabnzbd_is_downloading_d_items]
    mov      rcx, r14
    mov      edx, 1
    call     usage_set
L_test_slots_1:
    mov      r13b, 1
    xor      r15d, r15d
    jmp      L_do_json_free
L_branch_3:
    lea      r8, [s_the_response_was_not_understood]
    mov      rcx, rbx
    mov      edx, 6
    jmp      L_do_err_set_4
L_next_3:
    lea      r8, [s_sabnzbd_did_not_return_its_history_list]
L_next_4:
    mov      rcx, rbx
    mov      edx, 1
L_do_err_set_4:
    call     err_set
    jmp      L_next_2
L_next_5:
    lea      r8, [s_sabnzbd_has_no_active_downloads]
    mov      rcx, r14
    xor      edx, edx
L_do_usage_set_3:
    call     usage_set
    mov      r13b, 1
    jmp      L_do_json_free
L_test_status_0:
    lea      r8, [s_sabnzbd_returned_an_incomplete_history_entry]
    jmp      L_next_4
L_cookie_error:
    mov      rcx, qword ptr [rsp + 6320]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
check_sabnzbd_usage ENDP

; check_arr_usage(Providers *providers, const ProgramSettings *settings, UsageResult *out, Err *err) -> bool
check_arr_usage PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 7784
    .endprolog
    mov      r15, r9
    mov      r14, r8
    mov      r12, rdx
    mov      rdi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 7776], rax
    mov      ecx, dword ptr [rdx]
    call     app_name
    mov      rbx, rax
    mov      ecx, URL_BYTES
    call     xalloc
    mov      rsi, rax
    lea      r8, [rsp + 5576]
    mov      rcx, r12
    mov      rdx, rax
    mov      r9, r15
    call     arr_connection
    test     al, al
    je       L_next
    lea      rcx, [rsp + 5576]
    call     str_blank
    test     al, al
    je       L_do_endpoint
    lea      r8, [s_s_s_api_key_is_missing]
    mov      rcx, r15
    mov      edx, 1
    mov      r9, rbx
    call     err_set
    jmp      L_next
L_do_endpoint:
    lea      rdx, [s_api_v3_command]
    lea      r8, [rsp + 1408]
    mov      rcx, rsi
    mov      r9, r15
    call     endpoint
    test     al, al
    je       L_next
    mov      qword ptr [rsp + 32], r15
    lea      rdx, [rsp + 1408]
    lea      r8, [rsp + 5576]
    lea      r12, [rsp + 72]
    mov      rcx, rdi
    mov      r9, r12
    call     get_json
    mov      rdi, qword ptr [r12]
    test     al, al
    je       L_next_2
    mov      rax, qword ptr [rdi]
    cmp      dword ptr [rax], 5
    jne      L_do_err_set
    mov      r12, qword ptr [rax + 24]
    test     r12, r12
    je       L_do_usage_set
    mov      qword ptr [rsp + 48], r14
    mov      qword ptr [rsp + 56], rbx
    mov      qword ptr [rsp + 40], rdi
    xor      ebx, ebx
    lea      r14, [s_status]
    lea      rdi, [s_name]
    lea      rbp, [s_started]
    lea      r13, [check_arr_usage_routine]
L_do_json_string:
    mov      rcx, r12
    mov      rdx, r14
    call     json_string
    cmp      word ptr [rax], 0
    je       L_do_err_set_2
    mov      rcx, r12
    mov      rdx, rdi
    call     json_string
    cmp      word ptr [rax], 0
    je       L_do_err_set_2
    mov      rcx, r12
    mov      rdx, r14
    call     json_text
    mov      rcx, rax
    mov      rdx, rbp
    call     str_ieq
    test     al, al
    je       L_loop_const_jsonvalue_command_3
    mov      rcx, r12
    mov      rdx, rdi
    call     json_text
    mov      rbp, rax
    xor      edi, edi
L_do_str_ieq:
    mov      rdx, qword ptr [rdi + r13]
    mov      rcx, rbp
    call     str_ieq
    test     al, al
    jne      L_do_json_text
    cmp      rdi, 64
    lea      rdi, [rdi + 8]
    jne      L_do_str_ieq
L_do_json_text:
    test     al, al
    jne      L_loop_const_jsonvalue_command_2
    mov      rcx, r12
    lea      rdx, [s_commandname]
    call     json_text
    mov      rbp, rax
    cmp      word ptr [rax], 0
    jne      L_loop_int_i_0_i_count_i
    mov      rcx, r12
    lea      rdx, [s_name]
    call     json_text
    mov      rbp, rax
L_loop_int_i_0_i_count_i:
    test     ebx, ebx
    mov      qword ptr [rsp + 64], rbx
    jle      L_test_listed_count_int
    mov      ebx, ebx
    xor      edi, edi
    xor      r14d, r14d
L_do_wide_compare:
    mov      rcx, qword ptr [rsp + 8*rdi + 1280]
    mov      rdx, rbp
    call     wide_compare
    test     eax, eax
    sete     al
    or       r14b, al
    inc      rdi
    cmp      rbx, rdi
    jne      L_do_wide_compare
    jmp      L_test_listed_count_int_2
L_test_listed_count_int:
    xor      r14d, r14d
L_test_listed_count_int_2:
    mov      rbx, qword ptr [rsp + 64]
    cmp      ebx, 16
    setge    al
    or       al, r14b
    test     al, 1
    jne      L_loop_const_jsonvalue_command
    movsxd   rax, ebx
    inc      ebx
    mov      qword ptr [rsp + 8*rax + 1280], rbp
L_loop_const_jsonvalue_command:
    lea      r14, [s_status]
L_loop_const_jsonvalue_command_2:
    lea      rdi, [s_name]
    lea      rbp, [s_started]
L_loop_const_jsonvalue_command_3:
    mov      r12, qword ptr [r12 + 32]
    test     r12, r12
    jne      L_do_json_string
    test     ebx, ebx
    mov      rdi, qword ptr [rsp + 40]
    mov      r12, rbx
    mov      rbx, qword ptr [rsp + 56]
    mov      r14, qword ptr [rsp + 48]
    jle      L_do_usage_set
    xor      r13d, r13d
    lea      r15, [rsp + 80]
    mov      r8d, 1200
    mov      rcx, r15
    xor      edx, edx
    call     fill_bytes
    mov      ebp, r12d
    lea      r12, [s_punctuation_3]
L_do_str_cat:
    test     r13, r13
    je       L_do_str_cat_2
    mov      edx, 600
    mov      rcx, r15
    mov      r8, r12
    call     str_cat
L_do_str_cat_2:
    mov      r8, qword ptr [rsp + 8*r13 + 1280]
    mov      edx, 600
    mov      rcx, r15
    call     str_cat
    inc      r13
    cmp      rbp, r13
    jne      L_do_str_cat
    mov      qword ptr [rsp + 32], r15
    lea      r8, [s_s_is_running_s]
    mov      rcx, qword ptr [rsp + 48]
    mov      edx, 1
    mov      r9, qword ptr [rsp + 56]
    call     usage_set
    mov      bl, 1
    jmp      L_branch
L_next:
    xor      edi, edi
L_next_2:
    xor      ebx, ebx
L_do_json_free:
    mov      rcx, rdi
    call     json_free
    lea      rcx, [rsp + 5576]
    mov      r8d, 2200
    xor      edx, edx
    call     fill_bytes
    mov      rcx, rsi
    call     xfree
    mov      rax, qword ptr [rsp + 7776]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebx
    add      rsp, 7784
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_do_err_set:
    lea      r8, [s_the_response_was_not_understood]
    mov      rcx, r15
    mov      edx, 6
    call     err_set
    jmp      L_next_2
L_do_usage_set:
    lea      r8, [s_s_is_not_running_any_tasks]
    mov      rcx, r14
    xor      edx, edx
    mov      r9, rbx
    call     usage_set
    mov      bl, 1
    jmp      L_do_json_free
L_do_err_set_2:
    lea      r8, [s_the_application_returned_an_incomplete_task_lis]
    mov      rcx, r15
    mov      edx, 1
    call     err_set
    xor      ebx, ebx
L_branch:
    mov      rdi, qword ptr [rsp + 40]
    jmp      L_do_json_free
L_cookie_error:
    mov      rcx, qword ptr [rsp + 7776]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
check_arr_usage ENDP

; check_pulsarr_usage(Providers *providers, const ProgramSettings *settings, UsageResult *out, Err *err) ->
; bool
check_pulsarr_usage PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 15544
    .endprolog
    mov      rsi, r9
    mov      rdi, r8
    mov      r15, rdx
    mov      rbx, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 15536], rax
    lea      r14, [rsp + 4344]
    mov      r8d, 2264
    mov      rcx, r14
    xor      edx, edx
    call     fill_bytes
    xorps    xmm0, xmm0
    movaps   xmmword ptr [rsp + 112], xmm0
    movaps   xmmword ptr [rsp + 96], xmm0
    movaps   xmmword ptr [rsp + 80], xmm0
    movaps   xmmword ptr [rsp + 64], xmm0
    movaps   xmmword ptr [rsp + 48], xmm0
    lea      rcx, [rsp + 144]
    mov      r8d, 4200
    xor      edx, edx
    call     fill_bytes
    mov      r8, qword ptr [rbx + 288]
    lea      rcx, [rsp + 13488]
    mov      edx, 1024
    test     r8, r8
    je       L_do_pulsarr_data_directory
    call     str_copy
    jmp      L_do_read_pulsarr_address
L_do_pulsarr_data_directory:
    call     pulsarr_data_directory
L_do_read_pulsarr_address:
    lea      rcx, [rsp + 13488]
    lea      rdx, [rsp + 140]
    lea      r12, [rsp + 12976]
    mov      r9d, 256
    mov      r8, r12
    call     read_pulsarr_address
    mov      rcx, r12
    call     wide_length
    test     rax, rax
    je       L_do_str_fmt
L_branch:
    cmp      word ptr [rsp + 2*rax + 12974], 47
    jne      L_do_str_fmt
    mov      word ptr [rsp + 2*rax + 12974], 0
    dec      rax
    jne      L_branch
L_do_str_fmt:
    mov      r9d, dword ptr [rsp + 140]
    mov      qword ptr [rsp + 32], r12
    lea      r8, [s_http_127_0_0_1_d_s_v1_watchlist_workflow_status]
    lea      r12, [rsp + 8808]
    mov      edx, URL_CHARS
    mov      rcx, r12
    call     str_fmt
    add      r15, PROGRAM_KEY
    lea      r13, [rsp + 6608]
    mov      edx, KEY_CHARS
    mov      rcx, r13
    mov      r8, r15
    call     str_copy
    mov      rcx, r13
    call     str_trim
    mov      qword ptr [rsp + 56], r12
    mov      dword ptr [rsp + 88], 30000
    cmp      word ptr [r13], 0
    je       L_next
    mov      qword ptr [rsp + 32], rsi
    lea      r8, [s_x_api_key_2]
    lea      r9, [rsp + 6608]
    mov      edx, 1132
    mov      rcx, r14
    call     header_line
    mov      qword ptr [rsp + 64], r14
    test     al, al
    je       L_do_fill_bytes
L_next:
    mov      rcx, qword ptr [rbx + 8]
    lea      rdx, [rsp + 48]
    lea      r8, [rsp + 144]
    call     qword ptr [rbx]
    mov      ecx, eax
    mov      rdx, rsi
    call     http_check
    mov      ebx, eax
    xor      ebp, ebp
    lea      rcx, [rsp + 6608]
    mov      r8d, 2200
    xor      edx, edx
    call     fill_bytes
    lea      rcx, [rsp + 4344]
    mov      r8d, 2264
    xor      edx, edx
    call     fill_bytes
    test     bl, bl
    je       L_branch_3
    mov      ecx, dword ptr [rsp + 144]
    mov      eax, ecx
    and      eax, -3
    cmp      eax, 401
    jne      L_do_require_success
    lea      r8, [s_pulsarr_turned_the_check_away_because_it_needs]
    mov      rcx, rsi
    mov      edx, 1
    call     err_set
    jmp      L_do_json_parse_utf8
L_do_fill_bytes:
    xor      ebp, ebp
    lea      rcx, [rsp + 6608]
    mov      r8d, 2200
    xor      edx, edx
    call     fill_bytes
    lea      rcx, [rsp + 4344]
    mov      r8d, 2264
    xor      edx, edx
    call     fill_bytes
    jmp      L_branch_3
L_do_require_success:
    mov      rdx, rsi
    call     require_success
L_do_json_parse_utf8:
    test     al, al
    je       L_test_ok
    mov      rcx, qword ptr [rsp + 4320]
    mov      rdx, qword ptr [rsp + 4328]
    call     json_parse_utf8
    mov      rbx, rax
    test     rax, rax
    je       L_test_body
    mov      rcx, qword ptr [rbx]
    lea      rdx, [s_status]
    call     json_text
    mov      r14, rax
    lea      rdx, [s_starting]
    mov      rcx, rax
    call     wide_compare
    test     eax, eax
    je       L_branch_2
    lea      rdx, [s_stopping]
    mov      rcx, r14
    call     wide_compare
    test     eax, eax
    je       L_branch_2
    lea      rdx, [s_running_2]
    mov      rcx, r14
    call     wide_compare
    test     eax, eax
    je       L_next_2
    lea      rdx, [s_stopped]
    mov      rcx, r14
    call     wide_compare
    test     eax, eax
    je       L_next_2
    lea      r8, [s_pulsarr_did_not_return_a_recognized_workflow_st]
    mov      rcx, rsi
    mov      edx, 1
    jmp      L_do_err_set
L_test_ok:
    xor      ebp, ebp
    jmp      L_do_http_response_free
L_branch_2:
    lea      r8, [s_pulsarr_is_syncing_watchlists]
    mov      rcx, rdi
    mov      edx, 1
    jmp      L_do_usage_set
L_test_body:
    lea      r8, [s_the_response_was_not_understood]
    mov      rcx, rsi
    mov      edx, 6
L_do_err_set:
    call     err_set
    mov      ebp, eax
    jmp      L_do_json_free
L_next_2:
    lea      r8, [s_pulsarr_is_not_starting_or_stopping]
    mov      rcx, rdi
    xor      edx, edx
L_do_usage_set:
    call     usage_set
    mov      bpl, 1
L_do_json_free:
    mov      rcx, rbx
    call     json_free
L_do_http_response_free:
    lea      rcx, [rsp + 144]
    call     http_response_free
L_branch_3:
    mov      rax, qword ptr [rsp + 15536]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebp
    add      rsp, 15544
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
    mov      rcx, qword ptr [rsp + 15536]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
check_pulsarr_usage ENDP

; usage_set(UsageResult *out, UsageState state, const wchar_t *format, ...)
usage_set PROC PRIVATE FRAME
    frame_space 56
    .endprolog
    lea      rax, [rsp + 88]
    mov      qword ptr [rax], r9
    mov      r9, qword ptr [stack_cookie]
    xor      r9, rsp
    mov      qword ptr [rsp + 48], r9
    mov      dword ptr [rcx], edx
    mov      qword ptr [rsp + 40], rax
    add      rcx, 4
    mov      edx, 1024
    mov      r9, rax
    call     str_vfmt
    mov      rax, qword ptr [rsp + 48]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 56
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 48]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
usage_set ENDP

; header_line(wchar_t *dst, size_t cap, const wchar_t *name, const wchar_t *value, Err *err) -> bool
header_line PROC PRIVATE FRAME
    ; Builds a "Name: value" header line. A value with control characters could smuggle extra headers, so it is
    ; refused.
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      rbx, r9
    mov      rsi, r8
    mov      rdi, rdx
    mov      r14, rcx
    mov      rcx, r9
    call     str_has_control
    test     al, al
    je       L_do_str_fmt
    mov      rcx, qword ptr [rsp + 112]
    lea      r8, [s_the_request_could_not_be_built]
    mov      edx, 6
    call     err_set
    jmp      L_return
L_do_str_fmt:
    mov      qword ptr [rsp + 32], rbx
    lea      r8, [s_s_s]
    mov      rcx, r14
    mov      rdx, rdi
    mov      r9, rsi
    call     str_fmt
    mov      al, 1
L_return:
    add      rsp, 40
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
header_line ENDP

; require_success(int status, Err *err) -> bool
require_success PROC PRIVATE FRAME
    frame_space 40
    .endprolog
    mov      r9d, ecx
    lea      eax, [r9 - 200]
    cmp      eax, 100
    jae      L_test_status_300_status_400
    mov      al, 1
    jmp      L_return
L_test_status_300_status_400:
    lea      eax, [r9 - 300]
    cmp      eax, 99
    ja       L_test_status_401_status_403
    lea      r8, [s_the_application_address_redirected_enter_its_di]
    jmp      L_do_err_set
L_test_status_401_status_403:
    mov      eax, r9d
    and      eax, -3
    cmp      eax, 401
    jne      L_do_err_set_2
    lea      r8, [s_access_was_denied_check_the_api_key_or_wait_for]
L_do_err_set:
    mov      rcx, rdx
    mov      edx, 1
    call     err_set
    jmp      L_return
L_do_err_set_2:
    lea      r8, [s_the_update_service_returned_http_d]
    mov      rcx, rdx
    mov      edx, 1
    call     err_set
    nop
L_return:
    add      rsp, 40
    ret
require_success ENDP

; find_sabnzbd_config(wchar_t *dst, size_t cap)
find_sabnzbd_config PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 12384
    .endprolog
    mov      rsi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 12376], rax
    lea      rax, [rsp + 8280]
    ; A SABnzbd Windows service is started with "-f <path to sabnzbd.ini>".
    mov      qword ptr [rsp + 32], rax
    mov      qword ptr [rsp + 40], 2048
    lea      rdx, [s_system_currentcontrolset_services_sabnzbd_param]
    lea      r9, [s_appparameters]
    mov      rcx, -2147483646
    xor      r8d, r8d
    call     reg_read_string
    test     al, al
    je       L_do_folder_local_app_data
    lea      rcx, [rsp + 8280]
    call     str_blank
    test     al, al
    jne      L_do_folder_local_app_data
    lea      rbx, [rsp + 2104]
    mov      dword ptr [rbx], 0
    lea      r8, [s_sabnzbd_s]
    lea      rdi, [rsp + 4152]
    lea      r9, [rsp + 8280]
    mov      edx, 2064
    mov      rcx, rdi
    call     str_fmt
    mov      rcx, rdi
    mov      rdx, rbx
    call     proc_split_command_line
    mov      rdi, rax
    test     rax, rax
    sete     al
    mov      r13d, dword ptr [rbx]
    lea      ecx, [r13 - 1]
    cmp      ecx, 2
    setl     cl
    or       cl, al
    je       L_test_wcscmp_arguments_i_l_f
    test     rdi, rdi
    jne      L_do_LocalFree
    jmp      L_do_folder_local_app_data
L_test_wcscmp_arguments_i_l_f:
    mov      r12d, 1
    lea      rbx, [s_f]
    lea      r14, [s_config_file]
L_do_wide_compare:
    mov      r15, qword ptr [rdi + 8*r12]
    mov      rcx, r15
    mov      rdx, rbx
    call     wide_compare
    test     eax, eax
    je       L_do_path_is_absolute
    mov      rcx, r15
    mov      rdx, r14
    call     wide_compare
    test     eax, eax
    jne      L_loop_int_i_1_arguments_i_coun
L_do_path_is_absolute:
    mov      rcx, qword ptr [rdi + 8*r12 + 8]
    call     path_is_absolute
    test     al, al
    jne      L_do_str_copy
    mov      r13d, dword ptr [rsp + 2104]
L_loop_int_i_1_arguments_i_coun:
    inc      r12
    lea      eax, [r13 - 1]
    cdqe
    cmp      r12, rax
    jl       L_do_wide_compare
L_do_LocalFree:
    mov      rcx, rdi
    call     qword ptr [__imp_LocalFree]
L_do_folder_local_app_data:
    lea      rdi, [rsp + 2104]
    mov      edx, 1024
    mov      rcx, rdi
    call     folder_local_app_data
    lea      r9, [s_sabnzbd_2]
    lea      rbx, [rsp + 56]
    mov      edx, 1024
    mov      rcx, rbx
    mov      r8, rdi
    call     path_join
    lea      r9, [s_sabnzbd_ini]
    mov      edx, 1024
    mov      rcx, rsi
    mov      r8, rbx
    call     path_join
L_branch:
    mov      rax, qword ptr [rsp + 12376]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 12384
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_do_str_copy:
    mov      r8, qword ptr [rdi + 8*r12 + 8]
    mov      edx, 1024
    mov      rcx, rsi
    call     str_copy
    mov      rcx, rdi
    call     qword ptr [__imp_LocalFree]
    jmp      L_branch
L_cookie_error:
    mov      rcx, qword ptr [rsp + 12376]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
find_sabnzbd_config ENDP

; sabnzbd_api(const SabnzbdConfig *config, const wchar_t *mode, wchar_t *dst, size_t cap)
sabnzbd_api PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 7216
    .endprolog
    mov      rsi, r8
    mov      rbx, rdx
    mov      rdi, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 7208], rax
    lea      r8, [rcx + 518]
    lea      r14, [rsp + 6696]
    mov      edx, 256
    mov      rcx, r14
    call     str_copy
    mov      rcx, r14
    call     wide_length
    test     rax, rax
    je       L_do_url_escape_data
L_branch:
    cmp      word ptr [rsp + 2*rax + 6694], 47
    jne      L_do_url_escape_data
    mov      word ptr [rsp + 2*rax + 6694], 0
    dec      rax
    jne      L_branch
L_do_url_escape_data:
    lea      rcx, [rdi + 1030]
    lea      r15, [rsp + 96]
    mov      r8d, 3300
    mov      rdx, r15
    call     url_escape_data
    mov      rcx, rdi
    mov      dx, 58
    call     wide_find
    test     rax, rax
    je       L_next
    cmp      word ptr [rdi], 91
    lea      rdx, [s_empty]
    lea      rax, [s_right_bracket]
    cmove    rax, rdx
    lea      rcx, [s_left_bracket]
    cmove    rcx, rdx
    jmp      L_next_2
L_next:
    lea      rax, [s_empty]
    mov      rcx, rax
L_next_2:
    mov      edx, dword ptr [rdi + 512]
    lea      r8, [s_https]
    lea      r9, [s_http]
    cmp      byte ptr [rdi + 516], 0
    cmovne   r9, r8
    mov      qword ptr [rsp + 80], r15
    mov      qword ptr [rsp + 72], rbx
    mov      qword ptr [rsp + 64], r14
    mov      dword ptr [rsp + 56], edx
    mov      qword ptr [rsp + 48], rax
    mov      qword ptr [rsp + 40], rdi
    mov      qword ptr [rsp + 32], rcx
    lea      r8, [s_s_s_s_s_d_s_api_mode_s_output_json_limit_20_api]
    mov      edx, URL_CHARS
    mov      rcx, rsi
    call     str_fmt
    mov      rax, qword ptr [rsp + 7208]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 7216
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 7208]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
sabnzbd_api ENDP

; get_json(Providers *providers, const wchar_t *url, const wchar_t *api_key, JsonDoc **doc, Err *err) -> bool
get_json PROC PRIVATE FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 6600
    .endprolog
    mov      rdi, r9
    mov      rbx, rcx
    mov      rsi, qword ptr [rsp + 6672]
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 6592], rax
    xorps    xmm0, xmm0
    movaps   xmmword ptr [rsp + 112], xmm0
    movaps   xmmword ptr [rsp + 96], xmm0
    movaps   xmmword ptr [rsp + 80], xmm0
    movaps   xmmword ptr [rsp + 64], xmm0
    movaps   xmmword ptr [rsp + 48], xmm0
    mov      qword ptr [r9], 0
    mov      qword ptr [rsp + 56], rdx
    mov      dword ptr [rsp + 88], 30000
    test     r8, r8
    je       L_branch
    mov      r9, r8
    cmp      word ptr [r8], 0
    je       L_branch
    mov      qword ptr [rsp + 32], rsi
    lea      r8, [s_x_api_key]
    lea      r14, [rsp + 4328]
    mov      edx, 1132
    mov      rcx, r14
    call     header_line
    test     al, al
    je       L_test_header_line_headers_coun
    mov      qword ptr [rsp + 64], r14
L_branch:
    mov      rcx, qword ptr [rbx + 8]
    lea      rdx, [rsp + 48]
    lea      r8, [rsp + 128]
    call     qword ptr [rbx]
    mov      ecx, eax
    mov      rdx, rsi
    call     http_check
    test     al, al
    je       L_test_header_line_headers_coun
    mov      ecx, dword ptr [rsp + 128]
    mov      rdx, rsi
    call     require_success
    test     al, al
    je       L_next
    mov      rcx, qword ptr [rsp + 4304]
    mov      rdx, qword ptr [rsp + 4312]
    call     json_parse_utf8
    mov      qword ptr [rdi], rax
    mov      dil, 1
    test     rax, rax
    jne      L_do_http_response_free
    lea      r8, [s_the_response_was_not_understood]
    mov      rcx, rsi
    mov      edx, 6
    call     err_set
    mov      edi, eax
    jmp      L_do_http_response_free
L_test_header_line_headers_coun:
    xor      edi, edi
    jmp      L_branch_2
L_next:
    xor      edi, edi
L_do_http_response_free:
    lea      rcx, [rsp + 128]
    call     http_response_free
L_branch_2:
    mov      rax, qword ptr [rsp + 6592]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, edi
    add      rsp, 6600
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 6592]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
get_json ENDP

; arr_connection(const ProgramSettings *settings, Url *url, wchar_t *key, size_t cap, Err *err) -> bool
arr_connection PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 4224
    .endprolog
    mov      r14, r9
    mov      rsi, r8
    mov      r15, rdx
    mov      rbx, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 4216], rax
    lea      rdi, [rcx + 6]
    lea      r12, [rsp + 44]
    mov      edx, URL_CHARS
    mov      rcx, r12
    mov      r8, rdi
    call     str_copy
    mov      rcx, r12
    call     wide_length
    test     rax, rax
    je       L_do_str_cat
L_branch:
    cmp      word ptr [rsp + 2*rax + 42], 47
    jne      L_do_str_cat
    mov      word ptr [rsp + 2*rax + 42], 0
    dec      rax
    jne      L_branch
L_do_str_cat:
    lea      r8, [s_slash]
    lea      r12, [rsp + 44]
    mov      edx, 2086
    mov      rcx, r12
    call     str_cat
    mov      rcx, r12
    mov      rdx, r15
    call     url_parse
    test     al, al
    je       L_do_err_set
    mov      rcx, r15
    call     url_is_http
    test     al, al
    je       L_do_err_set
    cmp      word ptr [r15 + 32], 0
    jne      L_do_err_set
    cmp      word ptr [r15 + 5228], 0
    jne      L_do_err_set
    cmp      word ptr [r15 + 9396], 0
    je       L_do_str_copy
L_do_err_set:
    lea      r8, [s_enter_an_http_or_https_application_address_with]
    mov      rcx, r14
    mov      edx, 1
    call     err_set
    mov      ebp, eax
L_branch_2:
    mov      rax, qword ptr [rsp + 4216]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebp
    add      rsp, 4224
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r14
    pop      r15
    ret
L_do_str_copy:
    lea      r8, [rbx + PROGRAM_KEY]
    mov      edx, KEY_CHARS
    mov      rcx, rsi
    call     str_copy
    mov      rcx, rsi
    call     str_trim
    mov      bpl, 1
    cmp      word ptr [rsi], 0
    jne      L_branch_2
    mov      ecx, 4250
    call     xalloc
    mov      r14, rax
    mov      ecx, dword ptr [rbx]
    mov      rdx, rdi
    xor      r8d, r8d
    mov      r9, rax
    call     discover_api_key
    lea      r8, [r14 + 2]
    mov      edx, KEY_CHARS
    mov      rcx, rsi
    call     str_copy
    mov      r8d, 4250
    mov      rcx, r14
    xor      edx, edx
    call     fill_bytes
    mov      rcx, r14
    call     xfree
    jmp      L_branch_2
L_cookie_error:
    mov      rcx, qword ptr [rsp + 4216]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
arr_connection ENDP

; endpoint(const Url *base, const wchar_t *relative, wchar_t *dst, size_t cap, Err *err) -> bool
endpoint PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      rdi, r9
    mov      rsi, r8
    mov      rbx, rdx
    mov      r14, rcx
    ; The usual API endpoint is a fixed suffix of a validated, slash-terminated base.
    lea      r12, [rcx + 1060]
    mov      rcx, r12
    call     wide_length
    test     rax, rax
    je       L_do_xalloc
    mov      r15, rax
    cmp      word ptr [r12 + 2*rax - 2], 47
    jne      L_do_xalloc
    cmp      word ptr [r14 + 5228], 0
    jne      L_do_xalloc
    cmp      word ptr [r14 + 9396], 0
    jne      L_do_xalloc
    lea      rdx, [s_punctuation_4]
    mov      rcx, rbx
    call     wide_find_any
    test     rax, rax
    jne      L_do_xalloc
    cmp      word ptr [rbx], 47
    jne      L_do_wide_length
L_do_xalloc:
    mov      ecx, URL_BYTES
    call     xalloc
    mov      r15, rax
    mov      rcx, r14
    mov      rdx, rbx
    mov      r8, rax
    call     url_resolve
    test     al, al
    je       L_do_xfree
    mov      r8d, URL_CHARS
    mov      rcx, r15
    mov      rdx, rsi
    call     url_format
    mov      rcx, r15
    call     xfree
L_branch:
    mov      al, 1
    jmp      L_return
L_do_xfree:
    mov      rcx, r15
    call     xfree
L_do_err_set:
    lea      r8, [s_the_address_could_not_be_built]
    mov      rcx, rdi
    mov      edx, 6
    call     err_set
    nop
L_return:
    add      rsp, 40
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r12
    pop      r14
    pop      r15
    ret
L_do_wide_length:
    mov      rcx, r14
    call     wide_length
    mov      r12, rax
    lea      rcx, [r14 + 544]
    call     wide_length
    add      r15, r12
    add      r15, rax
    add      r15, 3
    mov      r12d, dword ptr [r14 + 1056]
    cmp      r12d, 443
    je       L_loop_int_p_base_port_p_p_10
    cmp      r12d, 80
    jne      L_loop_int_p_base_port_p_p_10_2
    lea      rdx, [s_http]
    jmp      L_do_wide_compare
L_loop_int_p_base_port_p_p_10:
    lea      rdx, [s_https]
L_do_wide_compare:
    mov      rcx, r14
    call     wide_compare
    test     eax, eax
    je       L_do_wide_length_2
    inc      r15
    jmp      L_loop_int_p_base_port_p_p_10_3
L_loop_int_p_base_port_p_p_10_2:
    inc      r15
    test     r12d, r12d
    je       L_do_wide_length_2
L_loop_int_p_base_port_p_p_10_3:
    movsxd   rax, r12d
    imul     r12, rax, 66666667h
    mov      rcx, r12
    shr      rcx, 63
    sar      r12, 34
    add      r12d, ecx
    inc      r15
    add      eax, 9
    cmp      eax, 18
    ja       L_loop_int_p_base_port_p_p_10_3
L_do_wide_length_2:
    mov      rcx, rbx
    call     wide_length
    add      rax, r15
    cmp      rax, URL_CHARS
    jae      L_do_err_set
    mov      edi, URL_CHARS
    mov      r8d, URL_CHARS
    mov      rcx, r14
    mov      rdx, rsi
    call     url_format
    sub      rdi, r15
    lea      rcx, [rsi + 2*r15]
    mov      rdx, rdi
    mov      r8, rbx
    call     str_copy
    jmp      L_branch
endpoint ENDP

; check_arr(Providers *providers, const ProgramSettings *settings, UpdateResult *out, Err *err) -> bool
check_arr PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 6856
    .endprolog
    mov      r15, r9
    mov      rbx, r8
    mov      r14, rdx
    mov      r12, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 6848], rax
    mov      ecx, URL_BYTES
    call     xalloc
    mov      rsi, rax
    lea      r8, [rsp + 4648]
    mov      rcx, r14
    mov      rdx, rax
    mov      r9, r15
    call     arr_connection
    test     al, al
    je       L_next
    lea      rcx, [rsp + 4648]
    call     str_blank
    test     al, al
    je       L_do_endpoint
    mov      edx, dword ptr [r14]
    lea      rax, [s_this_application_s_api_key_was_not_found_automa]
    mov      qword ptr [rsp + 40], rax
    lea      r9, [s_empty]
    mov      qword ptr [rsp + 32], r9
    mov      rcx, rbx
    mov      r8d, 7
    call     result_set
    mov      bl, 1
    xor      r12d, r12d
    xor      edi, edi
    jmp      L_do_json_free
L_do_endpoint:
    lea      rdx, [s_api_v3_system_status]
    lea      r8, [rsp + 480]
    mov      rcx, rsi
    mov      r9, r15
    call     endpoint
    test     al, al
    je       L_next
    mov      qword ptr [rsp + 32], r15
    lea      rdx, [rsp + 480]
    lea      r8, [rsp + 4648]
    lea      rdi, [rsp + 56]
    mov      rcx, r12
    mov      r9, rdi
    call     get_json
    mov      rdi, qword ptr [rdi]
    test     al, al
    je       L_test_json_is_true_status_root
    mov      rcx, qword ptr [rdi]
    lea      rdx, [s_version]
    call     json_text
    mov      edx, 96
    mov      rcx, rax
    call     wide_nlength
    cmp      rax, 96
    jne      L_do_json_text
    lea      r8, [s_the_update_service_returned_an_overlong_value]
    jmp      L_do_err_set
L_next:
    xor      r12d, r12d
    xor      edi, edi
L_next_2:
    xor      ebx, ebx
L_do_json_free:
    mov      rcx, rdi
    call     json_free
    mov      rcx, r12
    call     json_free
    lea      rcx, [rsp + 4648]
    mov      r8d, 2200
    xor      edx, edx
    call     fill_bytes
    mov      rcx, rsi
    call     xfree
    mov      rax, qword ptr [rsp + 6848]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebx
    add      rsp, 6856
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_do_json_text:
    mov      rcx, qword ptr [rdi]
    lea      rdx, [s_version]
    call     json_text
    lea      r13, [rsp + 288]
    mov      edx, 96
    mov      rcx, r13
    mov      r8, rax
    call     str_copy
    lea      rdx, [rsp + 80]
    mov      rcx, r13
    call     version_parse
    test     al, al
    je       L_next_3
    mov      rcx, qword ptr [rdi]
    lea      rdx, [s_packageupdatemechanism]
    call     json_text
    mov      rbp, rax
    mov      rcx, qword ptr [rdi]
    lea      rdx, [s_isdocker]
    call     json_is_true
    test     al, al
    je       L_do_str_ieq
L_do_result_set:
    mov      edx, dword ptr [r14]
    lea      rax, [s_this_installation_uses_an_external_package_or_c]
    mov      qword ptr [rsp + 40], rax
    lea      rax, [s_empty]
    mov      qword ptr [rsp + 32], rax
    lea      r9, [rsp + 288]
    mov      rcx, rbx
    mov      r8d, 7
    call     result_set
    mov      bl, 1
    xor      r12d, r12d
    jmp      L_do_json_free
L_next_3:
    lea      r8, [s_the_application_returned_an_unrecognized_instal]
L_do_err_set:
    mov      rcx, r15
    mov      edx, 1
    call     err_set
L_test_json_is_true_status_root:
    xor      r12d, r12d
    jmp      L_next_2
L_do_str_ieq:
    cmp      word ptr [rbp], 0
    je       L_do_endpoint_2
    lea      rdx, [s_builtin]
    mov      rcx, rbp
    call     str_ieq
    test     al, al
    jne      L_do_endpoint_2
    lea      rdx, [s_0]
    mov      rcx, rbp
    call     wide_compare
    test     eax, eax
    jne      L_do_result_set
L_do_endpoint_2:
    lea      rdx, [s_api_v3_update]
    lea      r8, [rsp + 480]
    mov      rcx, rsi
    mov      r9, r15
    call     endpoint
    test     al, al
    je       L_test_json_is_true_status_root
    mov      qword ptr [rsp + 32], r15
    lea      rdx, [rsp + 480]
    lea      r8, [rsp + 4648]
    lea      rbp, [rsp + 48]
    mov      rcx, r12
    mov      r9, rbp
    call     get_json
    mov      r12, qword ptr [rbp]
    test     al, al
    je       L_next_2
    mov      rax, qword ptr [r12]
    cmp      dword ptr [rax], 5
    jne      L_next_4
    mov      rcx, qword ptr [rax + 24]
    test     rcx, rcx
    je       L_next_5
L_do_json_is_true:
    mov      rbp, rcx
    lea      rdx, [s_latest]
    call     json_is_true
    mov      rcx, qword ptr [rbp + 32]
    test     rcx, rcx
    je       L_do_json_text_2
    test     al, al
    je       L_do_json_is_true
L_do_json_text_2:
    test     al, al
    je       L_next_5
    lea      rdx, [s_version]
    mov      rcx, rbp
    call     json_text
    mov      edx, 96
    mov      rcx, rax
    call     wide_nlength
    cmp      rax, 96
    jne      L_do_json_text_3
    lea      r8, [s_the_update_service_returned_an_overlong_value]
    jmp      L_branch
L_next_4:
    lea      r8, [s_the_response_was_not_understood]
    mov      rcx, r15
    mov      edx, 6
L_do_err_set_2:
    call     err_set
    jmp      L_next_2
L_next_5:
    mov      edx, dword ptr [r14]
    lea      rax, [s_the_application_s_update_service_reports_no_new]
    mov      qword ptr [rsp + 40], rax
    mov      qword ptr [rsp + 32], r13
    mov      rcx, rbx
    mov      r8d, 2
    mov      r9, r13
L_do_result_set_2:
    call     result_set
    mov      bl, 1
    jmp      L_do_json_free
L_do_json_text_3:
    lea      rdx, [s_version]
    mov      rcx, rbp
    call     json_text
    lea      r13, [rsp + 96]
    mov      edx, 96
    mov      rcx, r13
    mov      r8, rax
    call     str_copy
    lea      rdx, [rsp + 64]
    mov      rcx, r13
    call     version_parse
    test     al, al
    je       L_next_6
    lea      rcx, [rsp + 64]
    lea      rdx, [rsp + 80]
    call     version_compare
    mov      r15d, eax
    lea      rdx, [s_installable]
    mov      rcx, rbp
    call     json_is_true
    test     r15d, r15d
    jle      L_next_7
    test     al, al
    jne      L_next_7
    mov      edx, dword ptr [r14]
    lea      rax, [s_a_newer_version_exists_but_the_application_s_up]
    mov      qword ptr [rsp + 40], rax
    mov      qword ptr [rsp + 32], r13
    lea      r9, [rsp + 288]
    mov      rcx, rbx
    mov      r8d, 7
    jmp      L_do_result_set_2
L_next_6:
    lea      r8, [s_the_application_returned_an_unrecognized_versio]
L_branch:
    mov      rcx, r15
    mov      edx, 1
    jmp      L_do_err_set_2
L_next_7:
    test     r15d, r15d
    setg     cl
    and      al, cl
    lea      rcx, [s_an_update_is_available_on_the_application_s_con]
    lea      r9, [s_the_application_s_configured_release_branch_is]
    cmovne   r9, rcx
    movzx    r8d, al
    or       r8d, 2
    mov      edx, dword ptr [r14]
    mov      qword ptr [rsp + 32], r13
    mov      qword ptr [rsp + 40], r9
    lea      r9, [rsp + 288]
    mov      rcx, rbx
    jmp      L_do_result_set_2
L_cookie_error:
    mov      rcx, qword ptr [rsp + 6848]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
check_arr ENDP

; check_installer(Providers *providers, ApplicationId id, UpdateResult *out, Err *err) -> bool
check_installer PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 9016
    .endprolog
    mov      r14, r9
    mov      qword ptr [rsp + 56], r8
    mov      ebp, edx
    mov      r15, rcx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 9008], rax
    mov      ecx, 4290
    call     xalloc
    mov      r13, rax
    mov      rsi, rax
    mov      ecx, 2240
    call     xalloc
    mov      rdi, rax
    mov      qword ptr [rsp + 72], 0
    xor      r12d, r12d
    lea      rcx, [rsp + 8816]
    mov      r8d, 192
    xor      edx, edx
    call     fill_bytes
    lea      rcx, [rsp + 4648]
    mov      r8d, 4168
    xor      edx, edx
    call     fill_bytes
    lea      rcx, [rsp + 4392]
    mov      r8d, 256
    xor      edx, edx
    call     fill_bytes
    mov      ecx, ebp
    mov      rdx, r13
    mov      r8, r14
    call     find_installation
    test     eax, eax
    js       L_test_found_0_3
    mov      ebx, eax
    mov      ecx, ebp
    mov      rdx, rdi
    mov      r8, r14
    call     read_pending
    test     eax, eax
    js       L_next_2
    je       L_test_found
    mov      dword ptr [rsp + 68], -1
    mov      rcx, rdi
    add      rcx, 192
    call     path_filename
    lea      r12, [rsp + 276]
    mov      edx, 1024
    mov      rcx, r12
    mov      r8, rax
    call     str_copy
    mov      rcx, r12
    mov      dx, 46
    call     wide_find_last
    test     rax, rax
    je       L_do_proc_find
    mov      word ptr [rax], 0
L_do_proc_find:
    lea      rcx, [rsp + 276]
    lea      rdx, [rsp + 84]
    mov      r8d, 1
    call     proc_find
    test     ebx, ebx
    je       L_branch
    test     eax, eax
    jg       L_branch
    lea      rdx, [rsp + 2328]
    mov      rcx, rsi
    call     version_parse
    test     al, al
    je       L_branch
    lea      r8, [rsp + 68]
    mov      rcx, rsi
    mov      rdx, rdi
    mov      r9, r14
    call     compare_versions
    test     al, al
    je       L_test_comparable_compare_versi
    cmp      dword ptr [rsp + 68], 0
    js       L_branch
    lea      rbx, [rsp + 2344]
    mov      ecx, ebp
    mov      rdx, rbx
    call     pending_path
    mov      rcx, rbx
    call     qword ptr [__imp_DeleteFileW]
    jmp      L_do_version_parse
L_branch:
    test     ebx, ebx
    lea      r9, [s_empty]
    cmovne   r9, r13
    lea      rax, [s_a_previous_installer_is_running_or_its_outcome]
    mov      qword ptr [rsp + 40], rax
    mov      qword ptr [rsp + 32], rdi
    mov      rcx, qword ptr [rsp + 56]
    mov      edx, ebp
    mov      r8d, 7
    jmp      L_do_result_set
L_test_found:
    test     ebx, ebx
    je       L_branch_3
L_do_version_parse:
    lea      rdx, [rsp + 2328]
    mov      rcx, rsi
    call     version_parse
    test     al, al
    je       L_branch_2
    add      r13, 192
    mov      rcx, r13
    call     file_exists
    test     al, al
    je       L_next
    cmp      ebp, 4
    jne      L_do_file_is_64bit_program
    lea      rbx, [rsp + 276]
    mov      rcx, rbx
    call     check_pulsarr_setup
    cmp      byte ptr [rbx], 1
    je       L_do_get_json
    lea      rax, [rsp + 278]
    mov      qword ptr [rsp + 40], rax
    lea      rax, [s_empty]
    mov      qword ptr [rsp + 32], rax
    mov      rcx, qword ptr [rsp + 56]
    mov      edx, 4
    jmp      L_test_found_0_2
L_branch_2:
    lea      rax, [s_the_installed_version_could_not_be_determined_s]
    jmp      L_test_found_0
L_branch_3:
    lea      rax, [s_no_supported_native_windows_installation_was_fo]
    mov      qword ptr [rsp + 40], rax
    lea      r9, [s_empty]
    mov      qword ptr [rsp + 32], r9
    mov      rcx, qword ptr [rsp + 56]
    mov      edx, ebp
    mov      r8d, 6
    jmp      L_do_result_set
L_test_comparable_compare_versi:
    xor      r12d, r12d
    jmp      L_test_found_0_3
L_next:
    lea      rax, [s_the_registered_application_files_were_not_found]
L_test_found_0:
    mov      qword ptr [rsp + 40], rax
    lea      rax, [s_empty]
    mov      qword ptr [rsp + 32], rax
    mov      rcx, qword ptr [rsp + 56]
    mov      edx, ebp
L_test_found_0_2:
    mov      r8d, 7
    mov      r9, rsi
L_do_result_set:
    call     result_set
    mov      r12b, 1
L_test_found_0_3:
    xor      r15d, r15d
    jmp      L_do_json_free
L_do_file_is_64bit_program:
    mov      rcx, r13
    call     file_is_64bit_program
    test     eax, eax
    js       L_do_err_set
    mov      ebx, eax
    mov      eax, ebp
    xor      eax, 1
    or       eax, ebx
    je       L_branch_4
    test     ebp, ebp
    je       L_do_get_json_2
L_do_get_json:
    cmp      ebp, 1
    lea      rax, [s_https_api_github_com_repos_sabnzbd_sabnzbd_rele]
    lea      rdx, [s_https_api_github_com_repos_jamcalli_pulsarr_rel]
    cmove    rdx, rax
    mov      qword ptr [rsp + 32], r14
    lea      rbx, [rsp + 72]
    mov      rcx, r15
    xor      r8d, r8d
    mov      r9, rbx
    call     get_json
    mov      r15, qword ptr [rbx]
    test     al, al
    je       L_next_3
    mov      rcx, qword ptr [r15]
    lea      rdx, [s_prerelease]
    call     json_get
    mov      rbx, rax
    mov      rcx, qword ptr [r15]
    lea      rdx, [s_draft]
    call     json_get
    mov      r13, rax
    mov      rcx, qword ptr [r15]
    lea      rdx, [s_assets]
    call     json_get
    mov      r12, rax
    test     rbx, rbx
    setne    al
    test     r13, r13
    setne    cl
    and      cl, al
    cmp      cl, 1
    jne      L_next_4
    mov      eax, dword ptr [rbx]
    lea      ecx, [rax - 1]
    cmp      ecx, 1
    ja       L_next_4
    mov      ecx, dword ptr [r13]
    cmp      ecx, 2
    jne      L_test_prerelease_draft_prerele_2
    test     r12, r12
    jne      L_do_json_text_2
    jmp      L_next_4
L_do_err_set:
    lea      r8, [s_the_installed_application_is_not_a_recognized_w]
    mov      rcx, r14
    mov      edx, 1
    call     err_set
L_next_2:
    xor      r15d, r15d
L_next_3:
    xor      r12d, r12d
L_do_json_free:
    mov      rcx, r15
    call     json_free
    mov      rcx, rsi
    call     xfree
    mov      rcx, rdi
    call     xfree
    mov      rax, qword ptr [rsp + 9008]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_finish
    mov      eax, r12d
    add      rsp, 9016
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_branch_4:
    lea      rax, [s_sabnzbd_s_current_windows_installer_is_64_bit_m]
    mov      qword ptr [rsp + 40], rax
    lea      rax, [s_empty]
    mov      qword ptr [rsp + 32], rax
    mov      rcx, qword ptr [rsp + 56]
    mov      edx, 1
    jmp      L_test_found_0_2
L_do_get_json_2:
    mov      qword ptr [rsp + 32], r14
    lea      rdx, [s_https_plex_tv_api_downloads_5_json]
    xor      r12d, r12d
    lea      r13, [rsp + 72]
    mov      rcx, r15
    xor      r8d, r8d
    mov      r9, r13
    call     get_json
    mov      r15, qword ptr [r13]
    test     al, al
    je       L_do_json_free
    mov      rcx, qword ptr [r15]
    lea      rdx, [s_computer]
    call     json_get
    lea      rdx, [s_windows]
    mov      rcx, rax
    call     json_get
    lea      rdx, [s_releases]
    mov      rcx, rax
    call     json_get
    test     rax, rax
    je       L_next_4
    cmp      dword ptr [rax], 5
    jne      L_next_4
    test     ebx, ebx
    lea      rcx, [s_windows_x86_64]
    lea      rbx, [s_windows_x86]
    cmovne   rbx, rcx
    mov      rcx, qword ptr [rax + 24]
    test     rcx, rcx
    je       L_do_result_set_2
    lea      r13, [s_build]
L_do_json_text:
    mov      r12, rcx
    mov      rdx, r13
    call     json_text
    mov      rcx, rax
    mov      rdx, rbx
    call     wide_compare
    mov      rcx, qword ptr [r12 + 32]
    test     rcx, rcx
    je       L_test_wcscmp_json_text_item_l
    test     eax, eax
    jne      L_do_json_text
L_test_wcscmp_json_text_item_l:
    test     eax, eax
    je       L_do_json_text_4
L_do_result_set_2:
    lea      rax, [s_plex_has_no_public_windows_release_for_this_ins]
    mov      qword ptr [rsp + 40], rax
    lea      rax, [s_empty]
    mov      qword ptr [rsp + 32], rax
    mov      rcx, qword ptr [rsp + 56]
    xor      edx, edx
    mov      r8d, 7
    mov      r9, rsi
    call     result_set
L_test_prerelease_draft_prerele:
    mov      r12b, 1
    jmp      L_do_json_free
L_test_prerelease_draft_prerele_2:
    cmp      ecx, 1
    sete     dl
    test     r12, r12
    setne    r8b
    test     dl, r8b
    je       L_next_4
L_do_json_text_2:
    cmp      dword ptr [r12], 5
    jne      L_next_4
    cmp      eax, 2
    je       L_branch_6
    cmp      ecx, 2
    je       L_branch_6
    mov      rcx, qword ptr [r15]
    lea      rdx, [s_tag_name]
    call     json_text
    mov      edx, 96
    mov      rcx, rax
    call     wide_nlength
    cmp      rax, 96
    je       L_next_5
    mov      rcx, qword ptr [r15]
    lea      rdx, [s_tag_name]
    call     json_text
    lea      rcx, [rsp + 84]
    mov      edx, 96
    mov      r8, rax
    call     str_copy
    lea      r8, [rsp + 82]
L_do_str_copy:
    cmp      word ptr [r8 + 2], 118
    lea      r8, [r8 + 2]
    je       L_do_str_copy
    lea      rbx, [rsp + 8816]
    mov      edx, 96
    mov      rcx, rbx
    call     str_copy
    cmp      ebp, 1
    lea      rax, [s_sabnzbd_s_win_setup_exe]
    lea      r8, [s_pulsarr_v_s_windows_x64_setup_exe]
    cmove    r8, rax
    lea      rcx, [rsp + 276]
    mov      edx, 160
    mov      r9, rbx
    call     str_fmt
    mov      rcx, qword ptr [r12 + 24]
    test     rcx, rcx
    je       L_branch_5
    lea      r12, [s_name]
    lea      r13, [rsp + 276]
L_do_json_text_3:
    mov      rbx, rcx
    mov      rdx, r12
    call     json_text
    mov      rcx, rax
    mov      rdx, r13
    call     wide_compare
    mov      rcx, qword ptr [rbx + 32]
    test     rcx, rcx
    je       L_test_wcscmp_json_text_item_l_2
    test     eax, eax
    jne      L_do_json_text_3
L_test_wcscmp_json_text_item_l_2:
    test     eax, eax
    je       L_do_json_text_5
L_branch_5:
    lea      r8, [s_the_latest_stable_release_has_no_supported_wind]
    jmp      L_branch_7
L_next_4:
    lea      r8, [s_the_response_was_not_understood]
    mov      rcx, r14
    mov      edx, 6
L_do_err_set_2:
    call     err_set
    jmp      L_next_3
L_branch_6:
    lea      r8, [s_the_release_feed_did_not_return_a_stable_publis]
    jmp      L_branch_7
L_do_json_text_4:
    lea      rdx, [s_version]
    mov      rcx, r12
    call     json_text
    mov      edx, 96
    mov      rcx, rax
    call     wide_nlength
    cmp      rax, 96
    je       L_next_5
    lea      rdx, [s_version]
    mov      rcx, r12
    call     json_text
    lea      rcx, [rsp + 8816]
    mov      edx, 96
    mov      r8, rax
    call     str_copy
    lea      rdx, [s_url]
    mov      rcx, r12
    call     json_text
    mov      edx, URL_CHARS
    mov      rcx, rax
    call     wide_nlength
    cmp      rax, URL_CHARS
    je       L_next_5
    lea      rdx, [s_url]
    mov      rcx, r12
    call     json_text
    lea      rcx, [rsp + 4648]
    mov      edx, URL_CHARS
    mov      r8, rax
    call     str_copy
    lea      rdx, [s_checksum]
    mov      rcx, r12
    call     json_text
    mov      edx, 128
    mov      rcx, rax
    call     wide_nlength
    cmp      rax, 128
    je       L_next_5
    lea      rdx, [s_checksum]
    mov      rcx, r12
    call     json_text
    lea      rbx, [rsp + 4392]
    mov      edx, 128
    mov      rcx, rbx
    mov      r8, rax
    call     str_copy
    mov      edx, 40
    mov      rcx, rbx
    call     is_hex
    test     al, al
    je       L_branch_9
    xor      r12d, r12d
    lea      rdx, [rsp + 4648]
    xor      ecx, ecx
    mov      r8, r14
    call     validate_download_url
    test     al, al
    je       L_do_json_free
    lea      rcx, [rsp + 8816]
    lea      r8, [rsp + 84]
    mov      rdx, rsi
    mov      r9, r14
    call     compare_versions
    mov      r12d, eax
    test     al, al
    je       L_do_json_free
    cmp      dword ptr [rsp + 84], 0
    jle      L_do_version_parse_2
    lea      rbx, [rsp + 8816]
    lea      r13, [rsp + 276]
    mov      rcx, rbx
    mov      rdx, r13
    call     version_parse
    mov      ecx, dword ptr [r13]
    test     ecx, ecx
    setg     dl
    and      dl, al
    cmp      dl, 1
    jne      L_do_result_set_3
    cmp      ecx, 1
    jne      L_do_version_parse_2
    cmp      dword ptr [rsp + 280], 42
    jg       L_do_version_parse_2
L_do_result_set_3:
    lea      rax, [s_this_older_plex_installer_requires_a_manual_upg]
    mov      qword ptr [rsp + 40], rax
    mov      qword ptr [rsp + 32], rbx
    mov      rcx, qword ptr [rsp + 56]
    xor      edx, edx
    mov      r8d, 7
    mov      r9, rsi
    call     result_set
    jmp      L_do_json_free
L_do_json_text_5:
    lea      rdx, [s_browser_download_url]
    mov      rcx, rbx
    call     json_text
    mov      edx, URL_CHARS
    mov      rcx, rax
    call     wide_nlength
    cmp      rax, URL_CHARS
    jne      L_do_json_text_6
L_next_5:
    lea      r8, [s_the_update_service_returned_an_overlong_value]
L_branch_7:
    mov      rcx, r14
    mov      edx, 1
    jmp      L_do_err_set_2
L_do_json_text_6:
    lea      rdx, [s_browser_download_url]
    mov      rcx, rbx
    call     json_text
    lea      rcx, [rsp + 4648]
    mov      edx, URL_CHARS
    mov      r8, rax
    call     str_copy
    lea      rdx, [s_digest]
    mov      rcx, rbx
    call     json_text
    mov      rbx, rax
    lea      rdx, [s_sha256]
    mov      r8d, 7
    mov      rcx, rax
    call     wide_ncompare
    test     eax, eax
    jne      L_branch_8
    add      rbx, 14
    mov      edx, 64
    mov      rcx, rbx
    call     is_hex
    test     al, al
    je       L_branch_8
    lea      rcx, [rsp + 4392]
    mov      edx, 128
    mov      r8, rbx
    call     str_copy
    lea      rdx, [rsp + 4648]
    mov      ecx, ebp
    mov      r8, r14
    call     validate_download_url
    test     al, al
    je       L_next_3
L_do_version_parse_2:
    lea      rbx, [rsp + 8816]
    lea      rdx, [rsp + 276]
    mov      rcx, rbx
    call     version_parse
    test     al, al
    je       L_branch_10
    lea      rcx, [rsp + 276]
    lea      rdx, [rsp + 2328]
    call     version_compare
    xor      r8d, r8d
    test     eax, eax
    setg     r8b
    lea      rax, [s_a_stable_update_is_available_from_the_official]
    lea      rcx, [s_the_installed_version_is_current_or_newer_than]
    cmovg    rcx, rax
    or       r8d, 2
    mov      qword ptr [rsp + 40], rcx
    mov      qword ptr [rsp + 32], rbx
    mov      rbx, qword ptr [rsp + 56]
    mov      rcx, rbx
    mov      edx, ebp
    mov      r9, rsi
    call     result_set
    lea      rcx, [rbx + RESULT_URL]
    lea      r8, [rsp + 4648]
    mov      edx, URL_CHARS
    call     str_copy
    add      rbx, RESULT_HASH
    lea      r8, [rsp + 4392]
    mov      edx, 80
    mov      rcx, rbx
    call     str_copy
    jmp      L_test_prerelease_draft_prerele
L_branch_8:
    lea      r8, [s_the_official_release_did_not_provide_a_sha_256]
    jmp      L_branch_7
L_branch_9:
    lea      r8, [s_the_official_plex_feed_did_not_provide_a_valid]
    jmp      L_branch_7
L_finish:
    mov      rcx, qword ptr [rsp + 9008]
    xor      rcx, rsp
    call     check_stack_cookie
L_branch_10:
    lea      r8, [s_the_published_version_could_not_be_compared_saf]
    jmp      L_branch_7
check_installer ENDP

; failure(ApplicationId id, const Err *err, UpdateResult *out)
failure PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 56
    .endprolog
    mov      rsi, r8
    mov      edi, ecx
    mov      rcx, rdx
    call     failure_message
    mov      qword ptr [rsp + 40], rax
    lea      r9, [s_empty]
    mov      qword ptr [rsp + 32], r9
    mov      rcx, rsi
    mov      edx, edi
    mov      r8d, 8
    call     result_set
    nop
    add      rsp, 56
    pop      rdi
    pop      rsi
    ret
failure ENDP

; find_installation(ApplicationId id, Installation *out, Err *err) -> int
find_installation PROC PRIVATE FRAME
    ; Returns 1 with the installation, 0 when the app is not installed, -1 on an unsafe registration.
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 1688
    movaps   xmmword ptr [rsp + 1664], xmm6
    .savexmm128 xmm6, 1664
    .endprolog
    mov      qword ptr [rsp + 80], r8
    mov      r15d, ecx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 1656], rax
    xor      edi, edi
    mov      r8d, 4290
    mov      qword ptr [rsp + 88], rdx
    mov      rcx, rdx
    xor      edx, edx
    call     fill_bytes
    cmp      r15d, 1
    lea      rax, [s_sabnzbd_3]
    lea      rcx, [s_b8a42c5e_7d91_4f8c_b5e3_9a7c6d8e2f10__is1]
    cmove    rcx, rax
    mov      qword ptr [rsp + 96], rcx
    mov      al, 1
    lea      rcx, [find_installation_hives]
    xorps    xmm6, xmm6
    lea      r12, [rsp + 1144]
    lea      r13, [rsp + 108]
    mov      r14, qword ptr [__imp_RegEnumKeyExW]
    lea      rbp, [rsp + 120]
    lea      rsi, [s_plex_media_server]
    mov      dword ptr [rsp + 76], r15d
L_test_regopenkeyexw_hives_h_un:
    mov      dword ptr [rsp + 72], eax
    mov      rax, qword ptr [rcx + 8*rdi]
    mov      qword ptr [rsp + 64], rax
    mov      dil, 1
    xor      eax, eax
L_do_RegOpenKeyExW:
    lea      rcx, [find_installation_views]
    mov      ebx, dword ptr [rcx + 4*rax]
    mov      r9d, ebx
    or       r9d, 131097
    lea      rax, [rsp + 112]
    mov      qword ptr [rsp + 32], rax
    mov      rcx, qword ptr [rsp + 64]
    lea      rdx, [s_software_microsoft_windows_currentversion_unins]
    xor      r8d, r8d
    call     qword ptr [__imp_RegOpenKeyExW]
    test     eax, eax
    jne      L_loop_int_v_0_v_2_v_2
    test     r15d, r15d
    je       L_next
    mov      rcx, qword ptr [rsp + 112]
    mov      rdx, qword ptr [rsp + 96]
    xor      r8d, r8d
    call     reg_key_exists
    test     al, al
    jne      L_branch_3
    jmp      L_do_RegCloseKey
L_next:
    xor      r15d, r15d
L_branch:
    mov      dword ptr [rsp + 108], 256
    mov      rcx, qword ptr [rsp + 112]
    movups   xmmword ptr [rsp + 48], xmm6
    movups   xmmword ptr [rsp + 32], xmm6
    mov      edx, r15d
    mov      r8, r12
    mov      r9, r13
    call     r14
    test     eax, eax
    je       L_do_reg_read_string
    cmp      eax, 259
    je       L_loop_int_v_0_v_2_v
    jmp      L_loop_dword_index_0_index
L_do_reg_read_string:
    mov      rcx, qword ptr [rsp + 112]
    mov      qword ptr [rsp + 32], rbp
    mov      qword ptr [rsp + 40], 512
    mov      rdx, r12
    xor      r8d, r8d
    lea      r9, [s_displayname]
    call     reg_read_string
    mov      rcx, rbp
    mov      rdx, rsi
    call     str_istarts
    test     al, al
    je       L_loop_dword_index_0_index
    movzx    eax, word ptr [rsp + 154]
    test     eax, 65503
    je       L_next_2
L_loop_dword_index_0_index:
    inc      r15d
    jmp      L_branch
L_loop_int_v_0_v_2_v:
    mov      r15d, dword ptr [rsp + 76]
L_do_RegCloseKey:
    mov      rcx, qword ptr [rsp + 112]
    call     qword ptr [__imp_RegCloseKey]
L_loop_int_v_0_v_2_v_2:
    mov      eax, 1
    xor      ebx, ebx
    test     dil, 1
    mov      edi, 0
    jne      L_do_RegOpenKeyExW
    mov      edi, 1
    test     byte ptr [rsp + 72], 1
    mov      eax, 0
    lea      rcx, [find_installation_hives]
    jne      L_test_regopenkeyexw_hives_h_un
    jmp      L_branch_2
L_next_2:
    mov      r8, qword ptr [rsp + 112]
    mov      rax, qword ptr [rsp + 80]
    mov      qword ptr [rsp + 48], rax
    mov      rax, qword ptr [rsp + 88]
    mov      qword ptr [rsp + 40], rax
    mov      dword ptr [rsp + 32], 0
    lea      r9, [rsp + 1144]
    mov      rcx, qword ptr [rsp + 64]
    mov      edx, ebx
L_do_read_installation_entry:
    call     read_installation_entry
    mov      ebx, eax
    mov      rcx, qword ptr [rsp + 112]
    call     qword ptr [__imp_RegCloseKey]
L_branch_2:
    mov      rax, qword ptr [rsp + 1656]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebx
    movaps   xmm6, xmmword ptr [rsp + 1664]
    add      rsp, 1688
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_branch_3:
    mov      r8, qword ptr [rsp + 112]
    mov      rax, qword ptr [rsp + 80]
    mov      qword ptr [rsp + 48], rax
    mov      rax, qword ptr [rsp + 88]
    mov      qword ptr [rsp + 40], rax
    mov      dword ptr [rsp + 32], r15d
    mov      rcx, qword ptr [rsp + 64]
    mov      edx, ebx
    mov      r9, qword ptr [rsp + 96]
    jmp      L_do_read_installation_entry
L_cookie_error:
    mov      rcx, qword ptr [rsp + 1656]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
find_installation ENDP

; read_pending(ApplicationId id, Pending *out, Err *err) -> int
read_pending PROC PRIVATE FRAME
    ; Returns 1 with the record, 0 when there is none, -1 when it cannot be trusted.
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 2112
    .endprolog
    mov      rdi, r8
    mov      rsi, rdx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2104], rax
    lea      rbx, [rsp + 56]
    mov      rdx, rbx
    call     pending_path
    lea      r8, [rsp + 48]
    lea      r9, [rsp + 40]
    mov      edx, 1048576
    mov      rcx, rbx
    call     file_read_all
    test     eax, eax
    je       L_do_json_parse_utf8
    mov      ecx, eax
    xor      eax, eax
    cmp      ecx, 1
    je       L_branch
    mov      rcx, qword ptr [rsp + 48]
    call     xfree
    jmp      L_next
L_do_json_parse_utf8:
    mov      rdx, qword ptr [rsp + 40]
    mov      rcx, qword ptr [rsp + 48]
    call     json_parse_utf8
    mov      rbx, rax
    mov      rcx, qword ptr [rsp + 48]
    call     xfree
    test     rbx, rbx
    je       L_next
    mov      rcx, qword ptr [rbx]
    lea      rdx, [s_version_2]
    call     json_string
    mov      r14, rax
    mov      rcx, qword ptr [rbx]
    lea      rdx, [s_installerpath]
    call     json_string
    mov      r15, rax
    jmp      L_do_wide_length
L_next:
    lea      r14, [s_empty]
    xor      ebx, ebx
    mov      r15, r14
L_do_wide_length:
    cmp      word ptr [r14], 0
    je       L_do_json_free
    cmp      word ptr [r15], 0
    je       L_do_json_free
    mov      rcx, r14
    call     wide_length
    cmp      rax, 95
    ja       L_do_json_free
    mov      rcx, r15
    call     wide_length
    cmp      rax, 1023
    ja       L_do_json_free
    mov      edx, 96
    mov      rcx, rsi
    mov      r8, r14
    call     str_copy
    add      rsi, 192
    mov      edx, 1024
    mov      rcx, rsi
    mov      r8, r15
    call     str_copy
    mov      rcx, rbx
    call     json_free
    mov      eax, 1
    jmp      L_branch
L_do_json_free:
    mov      rcx, rbx
    call     json_free
    lea      r8, [s_a_previous_installer_record_is_invalid_automati]
    mov      rcx, rdi
    mov      edx, 1
    call     err_set
    mov      eax, -1
L_branch:
    mov      rcx, qword ptr [rsp + 2104]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 2112
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2104]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
read_pending ENDP

; compare_versions(const wchar_t *left, const wchar_t *right, int *comparison, Err *err) -> bool
compare_versions PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 80
    .endprolog
    mov      rdi, r9
    mov      rsi, r8
    mov      rbx, rdx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 72], rax
    lea      rdx, [rsp + 56]
    call     version_parse
    test     al, al
    je       L_do_err_set
    lea      rdx, [rsp + 40]
    mov      rcx, rbx
    call     version_parse
    test     al, al
    je       L_do_err_set
    lea      rcx, [rsp + 56]
    lea      rdx, [rsp + 40]
    call     version_compare
    mov      dword ptr [rsi], eax
    mov      al, 1
    jmp      L_branch
L_do_err_set:
    lea      r8, [s_a_version_could_not_be_compared_safely]
    mov      rcx, rdi
    mov      edx, 1
    call     err_set
L_branch:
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
compare_versions ENDP

; pending_path(ApplicationId id, wchar_t *dst, size_t cap)
pending_path PROC PRIVATE FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 4264
    .endprolog
    mov      rsi, rdx
    mov      edi, ecx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 4256], rax
    lea      rbx, [rsp + 2208]
    mov      edx, 1024
    mov      rcx, rbx
    call     app_data_directory
    lea      r9, [s_pending]
    lea      r14, [rsp + 160]
    mov      edx, 1024
    mov      rcx, r14
    mov      r8, rbx
    call     path_join
    mov      ecx, edi
    call     app_key
    lea      r8, [s_s_json]
    lea      rdi, [rsp + 32]
    mov      edx, 64
    mov      rcx, rdi
    mov      r9, rax
    call     str_fmt
    mov      edx, 1024
    mov      rcx, rsi
    mov      r8, r14
    mov      r9, rdi
    call     path_join
    mov      rax, qword ptr [rsp + 4256]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    add      rsp, 4264
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 4256]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
pending_path ENDP

; is_hex(const wchar_t *text, size_t length) -> bool
is_hex PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    frame_space 40
    .endprolog
    mov      rdi, rdx
    mov      rsi, rcx
    call     wide_length
    cmp      rax, rdi
    jne      L_next
    movzx    eax, word ptr [rsi]
    test     ax, ax
    je       L_branch_2
    add      rsi, 2
    mov      rcx, 3F0000003Fh
L_branch:
    lea      edx, [rax - 48]
    cmp      dx, 10
    jb       L_loop_text_text
    movzx    edx, ax
    xor      eax, eax
    add      edx, -65
    cmp      edx, 37
    ja       L_return
    bt       rcx, rdx
    jae      L_return
L_loop_text_text:
    movzx    eax, word ptr [rsi]
    add      rsi, 2
    test     ax, ax
    jne      L_branch
L_branch_2:
    mov      al, 1
    jmp      L_return
L_next:
    xor      eax, eax
L_return:
    add      rsp, 40
    pop      rdi
    pop      rsi
    ret
is_hex ENDP

; validate_download_url(ApplicationId id, const wchar_t *text, Err *err) -> bool
validate_download_url PROC PRIVATE FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 40
    .endprolog
    mov      rsi, r8
    mov      rbx, rdx
    test     ecx, ecx
    je       L_next
    cmp      ecx, 1
    je       L_branch
    cmp      ecx, 4
    jne      L_test_prefix
    lea      r14, [s_https_github_com_jamcalli_pulsarr_releases_down]
    jmp      L_do_xalloc
L_branch:
    lea      r14, [s_https_github_com_sabnzbd_sabnzbd_releases_downl]
    jmp      L_do_xalloc
L_next:
    lea      r14, [s_https_downloads_plex_tv_plex_media_server_new]
L_do_xalloc:
    mov      ecx, URL_BYTES
    call     xalloc
    mov      rdi, rax
    mov      rcx, rbx
    mov      rdx, rax
    call     url_parse
    ; Path tricks such as "/../" could leave the publisher's folder while still matching the prefix.
    test     al, al
    je       L_do_xfree_2
    lea      rdx, [s_https]
    mov      rcx, rdi
    call     wide_compare
    test     eax, eax
    jne      L_do_xfree
    cmp      word ptr [rdi + 32], 0
    jne      L_do_xfree
    mov      rcx, rbx
    mov      rdx, r14
    call     str_istarts
    test     al, al
    je       L_do_xfree
    mov      rbx, rdi
    add      rbx, 1060
    lea      rdx, [s_exe_2]
    mov      rcx, rbx
    call     str_iends
    test     al, al
    je       L_do_xfree
    lea      rdx, [s_punctuation_5]
    mov      rcx, rbx
    call     wide_search
    test     rax, rax
    je       L_do_wide_find
L_do_xfree:
    mov      rcx, rdi
    call     xfree
L_branch_2:
    lea      r8, [s_the_release_contained_an_unsupported_installer]
    jmp      L_next_2
L_do_xfree_2:
    mov      rcx, rdi
    call     xfree
    lea      r8, [s_the_release_address_was_not_understood]
    mov      rcx, rsi
    mov      edx, 6
    jmp      L_do_err_set
L_test_prefix:
    lea      r8, [s_unsupported_windows_installer]
L_next_2:
    mov      rcx, rsi
    mov      edx, 1
L_do_err_set:
    call     err_set
    nop
L_return:
    add      rsp, 40
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_do_wide_find:
    mov      rcx, rbx
    mov      dx, 37
    call     wide_find
    mov      rbx, rax
    mov      rcx, rdi
    call     xfree
    test     rbx, rbx
    jne      L_branch_2
    mov      al, 1
    jmp      L_return
validate_download_url ENDP

; read_installation_entry(HKEY root, REGSAM view, HKEY entries, const wchar_t *name, ApplicationId id,
; Installation *out, Err *err) -> int
read_installation_entry PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 10296
    .endprolog
    mov      rsi, r9
    mov      rdi, r8
    mov      ebx, edx
    mov      r14, rcx
    mov      ebp, dword ptr [rsp + 10384]
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 10288], rax
    lea      r15, [rsp + 8240]
    mov      qword ptr [rsp + 32], r15
    mov      qword ptr [rsp + 40], 1024
    lea      r9, [s_installlocation]
    mov      rcx, r8
    mov      rdx, rsi
    xor      r8d, r8d
    call     reg_read_string
    lea      rdx, [s_quote]
    mov      rcx, r15
    call     str_trim_chars
    cmp      ebp, 1
    jne      L_do_reg_read_string
    lea      rax, [rsp + 4144]
    mov      qword ptr [rsp + 32], rax
    mov      qword ptr [rsp + 40], 1024
    lea      rdx, [s_software_sabnzbd]
    mov      rcx, r14
    mov      r8d, ebx
    xor      r9d, r9d
    call     reg_read_string
    test     al, al
    je       L_do_reg_read_string
    lea      rcx, [rsp + 8240]
    lea      r8, [rsp + 4144]
    mov      edx, 1024
    call     str_copy
L_do_reg_read_string:
    cmp      word ptr [rsp + 8240], 0
    jne      L_do_fill_bytes
    lea      r14, [rsp + 4144]
    mov      qword ptr [rsp + 32], r14
    mov      qword ptr [rsp + 40], 2048
    lea      r9, [s_uninstallstring]
    mov      rcx, rdi
    mov      rdx, rsi
    xor      r8d, r8d
    call     reg_read_string
    cmp      word ptr [r14], 34
    jne      L_do_str_blank
    lea      r14, [rsp + 4146]
    mov      rcx, r14
    mov      dx, 34
    call     wide_find
    test     rax, rax
    je       L_do_str_blank
    mov      word ptr [rax], 0
L_do_str_blank:
    mov      rcx, r14
    call     str_blank
    test     al, al
    jne      L_do_fill_bytes
    lea      rdx, [s_exe_2]
    mov      rcx, r14
    call     str_iends
    test     al, al
    je       L_do_fill_bytes
    lea      rcx, [rsp + 8240]
    mov      edx, 1024
    mov      r8, r14
    call     path_dirname
L_do_fill_bytes:
    test     ebp, ebp
    jne      L_do_path_is_absolute
    cmp      word ptr [rsp + 8240], 0
    jne      L_do_path_is_absolute
    lea      r14, [rsp + 2096]
    mov      r8d, 2048
    mov      rcx, r14
    xor      edx, edx
    call     fill_bytes
    cmp      ebx, 256
    lea      rax, [s_programw6432]
    lea      rcx, [s_programfiles_x86]
    cmove    rcx, rax
    mov      rdx, r14
    mov      r8d, 1024
    call     qword ptr [__imp_GetEnvironmentVariableW]
    lea      r9, [s_plex]
    lea      rbx, [rsp + 48]
    mov      edx, 1024
    mov      rcx, rbx
    mov      r8, r14
    call     path_join
    lea      r9, [s_plex_media_server]
    lea      rcx, [rsp + 8240]
    mov      edx, 1024
    mov      r8, rbx
    call     path_join
L_do_path_is_absolute:
    lea      rcx, [rsp + 8240]
    call     path_is_absolute
    test     al, al
    je       L_do_err_set
    mov      rbx, qword ptr [rsp + 10392]
    mov      qword ptr [rsp + 32], rbx
    mov      qword ptr [rsp + 40], 96
    lea      r9, [s_displayversion]
    mov      rcx, rdi
    mov      rdx, rsi
    xor      r8d, r8d
    call     reg_read_string
    cmp      ebp, 1
    lea      rax, [s_sabnzbd_exe]
    lea      rcx, [s_pulsarr_service_exe]
    cmove    rcx, rax
    test     ebp, ebp
    lea      r9, [s_plex_media_server_exe]
    cmovne   r9, rcx
    lea      rcx, [rbx + 192]
    lea      r8, [rsp + 8240]
    mov      edx, 1024
    call     path_join
    lea      rax, [rbx + 2242]
    mov      qword ptr [rsp + 32], rax
    mov      qword ptr [rsp + 40], 1024
    lea      r9, [s_inno_setup_selected_tasks]
    mov      rcx, rdi
    mov      rdx, rsi
    xor      r8d, r8d
    call     reg_read_string
    mov      byte ptr [rbx + 2240], al
    mov      eax, 1
    jmp      L_branch
L_do_err_set:
    mov      rcx, qword ptr [rsp + 10400]
    lea      r8, [s_the_application_s_registered_installation_direc]
    mov      edx, 1
    call     err_set
    mov      eax, -1
L_branch:
    mov      rcx, qword ptr [rsp + 10288]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 10296
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r14
    pop      r15
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 10288]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
read_installation_entry ENDP

; install_arr(Providers *providers, const ProgramSettings *settings, const UpdateResult *update, ULONGLONG
; deadline, UpdateResult *out, Err *err) -> bool
install_arr PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 15400
    .endprolog
    mov      r14, r9
    mov      r15, r8
    mov      rdi, rdx
    mov      r12, rcx
    mov      rbx, qword ptr [rsp + 15512]
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 15392], rax
    mov      ecx, URL_BYTES
    call     xalloc
    mov      rsi, rax
    xorps    xmm0, xmm0
    movaps   xmmword ptr [rsp + 160], xmm0
    movaps   xmmword ptr [rsp + 144], xmm0
    movaps   xmmword ptr [rsp + 128], xmm0
    movaps   xmmword ptr [rsp + 112], xmm0
    movaps   xmmword ptr [rsp + 96], xmm0
    xor      r13d, r13d
    lea      rcx, [rsp + 2240]
    mov      r8d, 4200
    xor      edx, edx
    call     fill_bytes
    mov      dword ptr [rsp + 92], 0
    lea      r8, [rsp + 13192]
    mov      rcx, rdi
    mov      rdx, rsi
    mov      r9, rbx
    call     arr_connection
    test     al, al
    je       L_test_arr_connection_settings_2
    lea      rdx, [s_api_v3_command]
    lea      rdi, [rsp + 9024]
    mov      rcx, rsi
    mov      r8, rdi
    mov      r9, rbx
    call     endpoint
    test     al, al
    je       L_next_2
    mov      qword ptr [rsp + 32], rbx
    lea      r8, [s_x_api_key]
    lea      r13, [rsp + 6568]
    lea      r9, [rsp + 13192]
    mov      edx, 1228
    mov      rcx, r13
    call     header_line
    test     al, al
    je       L_next_2
    lea      r8, [s_content_type_application_json_charset_utf_8]
    mov      edx, 1228
    mov      rcx, r13
    call     str_cat
    lea      rax, [s_post]
    lea      rdx, [rsp + 96]
    mov      qword ptr [rdx], rax
    mov      qword ptr [rdx + 8], rdi
    mov      qword ptr [rdx + 16], r13
    lea      rax, [install_arr_body]
    mov      qword ptr [rdx + 24], rax
    mov      qword ptr [rdx + 32], 54
    mov      dword ptr [rdx + 40], 30000
    mov      rcx, qword ptr [r12 + 8]
    lea      r8, [rsp + 2240]
    call     qword ptr [r12]
    mov      ecx, eax
    mov      rdx, rbx
    call     http_check
    test     al, al
    je       L_next_2
    mov      ecx, dword ptr [rsp + 2240]
    mov      rdx, rbx
    call     require_success
    test     al, al
    je       L_next_2
    mov      rcx, qword ptr [rsp + 6416]
    mov      rdx, qword ptr [rsp + 6424]
    call     json_parse_utf8
    mov      rdi, rax
    test     rax, rax
    je       L_next_4
    mov      rcx, qword ptr [rdi]
    lea      rdx, [s_id]
    call     json_get
    lea      rdx, [rsp + 92]
    mov      rcx, rax
    call     json_int
    test     al, al
    je       L_next_4
    ; A successful POST only accepts work. The server restart and running version prove completion.
    mov      rcx, qword ptr [rsp + 15504]
    mov      r8d, RESULT_BYTES
    mov      rdx, r15
    call     copy_bytes
    mov      r13, qword ptr [__imp_GetTickCount64]
    call     r13
    mov      rbp, rax
    add      rbp, 300000
    call     r13
    mov      qword ptr [rsp + 56], rbp
    cmp      rax, rbp
    jae      L_set_out_state
    add      r15, 200
    lea      rbp, [rsp + 188]
L_test_gettickcount64:
    call     r13
    add      rax, 5000
    cmp      rax, r14
    jae      L_branch_2
    mov      ecx, 5000
    call     qword ptr [__imp_Sleep]
    mov      r8d, 2052
    mov      rcx, rbp
    xor      edx, edx
    call     fill_bytes
    ; While the application restarts, requests fail. Those failures are expected and skipped.
    mov      rcx, rsi
    lea      rdx, [s_api_v3_system_status]
    lea      r13, [rsp + 9024]
    mov      r8, r13
    mov      r9, rbp
    call     endpoint
    test     al, al
    je       L_branch
    mov      qword ptr [rsp + 32], rbp
    mov      rcx, r12
    mov      rdx, r13
    lea      r8, [rsp + 13192]
    lea      r9, [rsp + 80]
    call     get_json
    mov      r13, qword ptr [rsp + 80]
    test     al, al
    je       L_next
    mov      rcx, qword ptr [r13]
    lea      rdx, [s_version]
    call     json_text
    mov      rcx, rax
    mov      rdx, r15
    lea      r8, [rsp + 68]
    mov      r9, rbp
    call     compare_versions
    test     al, al
    je       L_next
    cmp      dword ptr [rsp + 68], 0
    jns      L_do_json_text
    mov      r9d, dword ptr [rsp + 92]
    mov      edx, 64
    lea      rcx, [rsp + 6440]
    lea      r8, [s_api_v3_command_d]
    call     str_fmt
    mov      rcx, rsi
    lea      rdx, [rsp + 6440]
    lea      r8, [rsp + 9024]
    mov      r9, rbp
    call     endpoint
    test     al, al
    je       L_next
    mov      qword ptr [rsp + 32], rbp
    mov      rcx, r12
    lea      rdx, [rsp + 9024]
    lea      r8, [rsp + 13192]
    lea      r9, [rsp + 72]
    call     get_json
    mov      rbp, qword ptr [rsp + 72]
    test     al, al
    je       L_do_json_free
    mov      rcx, qword ptr [rbp]
    lea      rdx, [s_status]
    call     json_text
    mov      rcx, rax
    lea      rdx, [s_failed]
    call     str_ieq
    mov      byte ptr [rsp + 55], al
    mov      rcx, r13
    call     json_free
    mov      rcx, rbp
    call     json_free
    cmp      byte ptr [rsp + 55], 0
    je       L_test_ignored_kind_err_other
    jmp      L_set_out_state_2
L_branch:
    xor      ebp, ebp
    xor      r13d, r13d
    jmp      L_do_json_free
L_next:
    xor      ebp, ebp
L_do_json_free:
    mov      rcx, r13
    call     json_free
    mov      rcx, rbp
    call     json_free
L_test_ignored_kind_err_other:
    cmp      dword ptr [rsp + 188], 6
    mov      r13, qword ptr [__imp_GetTickCount64]
    lea      rbp, [rsp + 188]
    je       L_do_copy_bytes
    call     r13
    cmp      rax, qword ptr [rsp + 56]
    jb       L_test_gettickcount64
L_set_out_state:
    mov      rcx, qword ptr [rsp + 15504]
    mov      dword ptr [rcx + 4], 8
    add      rcx, 392
    lea      r8, [s_the_update_was_requested_but_the_new_running_ve]
L_do_str_copy:
    mov      edx, 1024
    call     str_copy
L_test_arr_connection_settings:
    mov      r13b, 1
    jmp      L_do_json_free_2
L_test_arr_connection_settings_2:
    xor      edi, edi
    jmp      L_do_json_free_2
L_next_2:
    xor      edi, edi
L_next_3:
    xor      r13d, r13d
L_do_json_free_2:
    mov      rcx, rdi
    call     json_free
    lea      rcx, [rsp + 2240]
    call     http_response_free
    lea      rcx, [rsp + 13192]
    mov      r8d, 2200
    xor      edx, edx
    call     fill_bytes
    lea      rcx, [rsp + 6568]
    mov      r8d, 2456
    xor      edx, edx
    call     fill_bytes
    mov      rcx, rsi
    call     xfree
    mov      rax, qword ptr [rsp + 15392]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, r13d
    add      rsp, 15400
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_next_4:
    lea      r8, [s_the_response_was_not_understood]
    mov      rcx, rbx
    mov      edx, 6
L_do_err_set:
    call     err_set
    jmp      L_next_3
L_branch_2:
    lea      r8, [s_the_update_took_too_long]
    mov      rcx, rbx
    mov      edx, 2
    jmp      L_do_err_set
L_do_copy_bytes:
    lea      rdx, [rsp + 188]
    mov      r8d, 2052
    mov      rcx, rbx
    call     copy_bytes
    jmp      L_next_3
L_do_json_text:
    mov      rbx, qword ptr [rsp + 15504]
    mov      dword ptr [rbx + 4], 5
    mov      rcx, qword ptr [r13]
    lea      rdx, [s_version]
    call     json_text
    lea      rcx, [rbx + 8]
    mov      edx, 96
    mov      r8, rax
    call     str_copy
    add      rbx, 392
    lea      r8, [s_update_installed_and_the_running_application_re]
    mov      edx, 1024
    mov      rcx, rbx
    call     str_copy
    mov      rcx, r13
    call     json_free
    jmp      L_test_arr_connection_settings
L_set_out_state_2:
    mov      rcx, qword ptr [rsp + 15504]
    mov      dword ptr [rcx + 4], 8
    add      rcx, 392
    lea      r8, [s_the_application_s_updater_failed_check_its_syst]
    jmp      L_do_str_copy
L_cookie_error:
    mov      rcx, qword ptr [rsp + 15392]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
install_arr ENDP

; install_windows(Providers *providers, const ProgramSettings *settings, const UpdateResult *update,
; UpdateResult *out, HANDLE lock, Err *err) -> bool
install_windows PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 17544
    .endprolog
    mov      rbx, r9
    mov      r13, r8
    mov      rsi, rdx
    mov      qword ptr [rsp + 112], rcx
    mov      r15, qword ptr [rsp + 17656]
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 17536], rax
    mov      ebp, dword ptr [rdx]
    xor      edi, edi
    mov      qword ptr [rsp + 144], rdi
    mov      ecx, 4290
    call     xalloc
    mov      r14, rax
    mov      ecx, 4290
    call     xalloc
    mov      r12, rax
    mov      qword ptr [rsp + 88], rax
    mov      qword ptr [rsp + 136], rdi
    mov      dword ptr [rsp + 132], 0
    lea      rcx, [rsp + 15488]
    mov      r8d, 2048
    xor      edx, edx
    call     fill_bytes
    mov      r8d, RESULT_BYTES
    mov      qword ptr [rsp + 72], rbx
    mov      rcx, rbx
    mov      rdx, r13
    call     copy_bytes
    mov      ecx, ebp
    mov      qword ptr [rsp + 104], r14
    mov      rdx, r14
    mov      r8, r15
    call     find_installation
    lea      rcx, [s_empty]
    test     eax, eax
    js       L_test_found_0
    mov      qword ptr [rsp + 96], r12
    mov      r12, rcx
    je       L_branch
    lea      rdi, [rsp + 9344]
    mov      edx, 1024
    mov      rcx, rdi
    call     app_data_directory
    lea      r9, [s_downloads]
    lea      r14, [rsp + 11392]
    mov      edx, 1024
    mov      rcx, r14
    mov      r8, rdi
    call     path_join
    mov      rcx, r14
    call     dir_create
    test     al, al
    je       L_next
    lea      rdi, [rsp + 9104]
    mov      edx, 40
    mov      rcx, rdi
    call     new_guid_text
    mov      ecx, ebp
    call     app_key
    mov      qword ptr [rsp + 32], rdi
    lea      r8, [s_s_s_exe]
    lea      rdi, [rsp + 9184]
    mov      edx, 80
    mov      rcx, rdi
    mov      r9, rax
    call     str_fmt
    lea      r14, [rsp + 15488]
    lea      r8, [rsp + 11392]
    mov      edx, 1024
    mov      rcx, r14
    mov      r9, rdi
    call     path_join
    lea      r8, [r13 + RESULT_URL]
    mov      qword ptr [rsp + 32], r15
    mov      rcx, qword ptr [rsp + 112]
    mov      edx, ebp
    mov      r9, r14
    call     download
    test     al, al
    je       L_set_ok
    lea      r8, [r13 + RESULT_HASH]
    lea      rdx, [rsp + 15488]
    mov      ecx, ebp
    mov      r9, r15
    call     verify_download
    xor      edi, edi
    mov      r14d, 0
    mov      ebx, 0
    test     al, al
    mov      rcx, r12
    je       L_do_providers_finish_service
    ; Downloads can take minutes. Capture the current launch options and service state after verification.
    cmp      ebp, 4
    lea      rbx, [s_pulsarr]
    lea      rax, [s_empty]
    cmove    rax, rbx
    cmp      ebp, 1
    lea      r12, [s_sabnzbd_3]
    cmove    rax, r12
    mov      qword ptr [rsp + 64], rax
    cmp      word ptr [rax], 0
    je       L_set_service_name
    mov      rcx, qword ptr [rsp + 64]
    call     service_state
    cmp      eax, 4
    ja       L_do_err_set
    mov      edi, eax
    mov      eax, 19
    bt       eax, edi
    jae      L_do_err_set
L_set_service_name:
    mov      r14d, ebp
    xor      r14d, 4
    mov      eax, edi
    or       eax, r14d
    jne      L_branch_2
L_do_err_set:
    lea      r8, [s_the_service_is_changing_state_or_cannot_be_chec]
    mov      r15, qword ptr [rsp + 17656]
    mov      rcx, r15
    mov      edx, 1
    call     err_set
    mov      rcx, qword ptr [rsp + 64]
    xor      edi, edi
L_test_found_0:
    xor      r14d, r14d
    xor      ebx, ebx
    jmp      L_do_providers_finish_service
L_branch:
    lea      r8, [s_the_windows_installation_was_removed_before_upd]
    mov      rcx, r15
    mov      edx, 1
    jmp      L_do_err_set_2
L_next:
    lea      r8, [s_the_download_folder_could_not_be_created]
    mov      rcx, r15
    mov      edx, 5
L_do_err_set_2:
    call     err_set
L_set_ok:
    xor      edi, edi
    xor      r14d, r14d
    xor      ebx, ebx
    mov      rcx, r12
L_do_providers_finish_service:
    ; FINISH can report a verification error even when ok is true. Recovery depends on service ownership only.
    lea      rax, [service_ensure_running]
    mov      qword ptr [rsp + 48], rax
    mov      qword ptr [rsp + 40], r15
    mov      rax, qword ptr [rsp + 72]
    mov      qword ptr [rsp + 32], rax
    mov      edx, r14d
    mov      r8d, edi
    mov      r9d, ebx
    call     providers_finish_service
    mov      ebx, eax
    ; Remove this invocation's downloaded installer, and all but the newest few installation logs.
    test     dil, dil
    jne      L_do_app_data_directory
    cmp      word ptr [rsp + 15488], 0
    je       L_do_app_data_directory
    lea      rcx, [rsp + 15488]
    call     qword ptr [__imp_DeleteFileW]
L_do_app_data_directory:
    lea      rsi, [rsp + 9344]
    mov      edx, 1024
    mov      rcx, rsi
    call     app_data_directory
    mov      rcx, rsi
    call     providers_prune_downloads
    mov      rcx, qword ptr [rsp + 136]
    test     rcx, rcx
    je       L_do_CloseHandle
    call     qword ptr [__imp_LocalFree]
L_do_CloseHandle:
    mov      rcx, qword ptr [rsp + 144]
    test     rcx, rcx
    je       L_do_xfree
    call     qword ptr [__imp_CloseHandle]
L_do_xfree:
    mov      rcx, qword ptr [rsp + 104]
    call     xfree
    mov      rcx, qword ptr [rsp + 88]
    call     xfree
    mov      rax, qword ptr [rsp + 17536]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_finish
    mov      eax, ebx
    add      rsp, 17544
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_branch_2:
    test     ebp, ebp
    lea      rax, [s_plex_media_server]
    cmove    r12, rax
    cmp      ebp, 4
    je       L_do_proc_find
    cmp      edi, 4
    je       L_do_proc_find
    mov      rax, qword ptr [rsp + 104]
    lea      rdx, [rax + 192]
    mov      rax, qword ptr [rsp + 17656]
    mov      qword ptr [rsp + 40], rax
    lea      rax, [rsp + 144]
    mov      qword ptr [rsp + 32], rax
    lea      r8, [rsp + 136]
    lea      r9, [rsp + 132]
    mov      rcx, r12
    call     get_running_application
    test     al, al
    jne      L_set_service_name_3
    xor      edi, edi
    xor      r14d, r14d
L_set_service_name_2:
    xor      ebx, ebx
    jmp      L_test_service_wait_state_servi_3
L_do_proc_find:
    cmp      ebp, 1
    jne      L_set_service_name_3
    cmp      edi, 4
    jne      L_set_service_name_3
    lea      rcx, [s_sabnzbd_3]
    lea      rdx, [rsp + 4824]
    mov      r8d, 2
    call     proc_find
    cmp      eax, 1
    jle      L_next_2
    lea      r8, [s_multiple_sabnzbd_instances_are_running_automati]
    mov      r15, qword ptr [rsp + 17656]
    mov      rcx, r15
    mov      edx, 1
    call     err_set
    jmp      L_test_service_wait_state_servi
L_set_service_name_3:
    cmp      ebp, 1
    jne      L_do_path_change_extension
    xor      r15d, r15d
    jmp      L_branch_3
L_do_path_change_extension:
    lea      r9, [s_log]
    lea      rcx, [rsp + 13440]
    lea      r8, [rsp + 15488]
    mov      edx, 1024
    call     path_change_extension
    lea      r8, [s_log_s]
    lea      r15, [rsp + 7024]
    mov      edx, 1040
    mov      rcx, r15
    lea      r9, [rsp + 13440]
    call     str_fmt
    lea      rax, [s_verysilent]
    mov      qword ptr [rsp + 4760], rax
    lea      rax, [s_suppressmsgboxes]
    mov      qword ptr [rsp + 4768], rax
    lea      rax, [s_sp]
    mov      qword ptr [rsp + 4776], rax
    lea      rax, [s_norestart]
    mov      qword ptr [rsp + 4784], rax
    lea      rax, [s_restartexitcode_3010]
    mov      qword ptr [rsp + 4792], rax
    mov      qword ptr [rsp + 4800], r15
    mov      eax, 6
    cmp      ebp, 4
    jne      L_test_providers_install_ready
    ; Existing service and firewall options must survive an unattended upgrade.
    lea      rax, [s_components_main_service]
    mov      qword ptr [rsp + 4808], rax
    mov      r8, qword ptr [rsp + 104]
    cmp      byte ptr [r8 + 2240], 1
    jne      L_do_err_set_3
    lea      rbx, [rsp + 152]
    mov      qword ptr [rbx], 0
    add      r8, 2242
    lea      r15, [rsp + 2712]
    mov      edx, 1024
    mov      rcx, r15
    call     str_copy
    lea      r8, [s_tasks]
    lea      rcx, [rsp + 4824]
    mov      edx, KEY_CHARS
    call     str_copy
    lea      rdx, [s_comma]
    mov      rcx, r15
    mov      r8, rbx
    call     wide_token
    test     rax, rax
    je       L_test_service_was_running_star
    mov      r15, rax
    mov      qword ptr [rsp + 80], 0
L_do_str_trim:
    mov      rcx, r15
    call     str_trim
    mov      rcx, r15
    lea      rdx, [s_startafterinstall]
    call     str_ieq
    ; Start Pulsarr afterwards only if it was running before.
    cmp      word ptr [r15], 0
    je       L_do_wide_token
    cmp      edi, 4
    sete     cl
    test     al, al
    je       L_test_is_start
    mov      rdx, qword ptr [rsp + 80]
    xor      dl, 1
    and      cl, dl
    je       L_do_wide_token
L_test_is_start:
    mov      rcx, qword ptr [rsp + 80]
    movzx    ecx, cl
    test     al, al
    mov      eax, 1
    cmovne   ecx, eax
    mov      qword ptr [rsp + 80], rcx
    cmp      word ptr [rsp + 4838], 0
    lea      rbx, [rsp + 4824]
    je       L_do_str_cat
    mov      edx, KEY_CHARS
    mov      rcx, rbx
    lea      r8, [s_comma]
    call     str_cat
L_do_str_cat:
    mov      edx, KEY_CHARS
    mov      rcx, rbx
    mov      r8, r15
    call     str_cat
L_do_wide_token:
    xor      ecx, ecx
    lea      rdx, [s_comma]
    lea      r8, [rsp + 152]
    call     wide_token
    mov      r15, rax
    test     rax, rax
    je       L_do_str_cat_2
    jmp      L_do_str_trim
L_next_2:
    mov      r15b, 1
L_branch_3:
    ; NSIS treats the last /D argument specially. Quote handling belongs to its parser, so let the official
    ; installer recover its registered existing directory instead.
    lea      rax, [s_s_2]
    mov      qword ptr [rsp + 4760], rax
    mov      dword ptr [rsp + 80], 1
    jmp      L_do_providers_install_ready
L_do_err_set_3:
    lea      r8, [s_pulsarr_s_saved_installation_options_could_not]
    mov      r15, qword ptr [rsp + 17656]
    mov      rcx, r15
    mov      edx, 1
    call     err_set
    xor      edi, edi
    mov      rcx, rbx
    jmp      L_test_found_0
L_test_service_was_running_star:
    mov      qword ptr [rsp + 80], 0
L_do_str_cat_2:
    cmp      edi, 4
    jne      L_next_3
    test     byte ptr [rsp + 80], 1
    jne      L_next_3
    cmp      word ptr [rsp + 4838], 0
    je       L_do_str_cat_3
    lea      r8, [s_comma]
    lea      rcx, [rsp + 4824]
    mov      edx, KEY_CHARS
    call     str_cat
L_do_str_cat_3:
    lea      r8, [s_startafterinstall]
    lea      rcx, [rsp + 4824]
    mov      edx, KEY_CHARS
    call     str_cat
L_next_3:
    lea      rax, [rsp + 4824]
    mov      qword ptr [rsp + 4816], rax
    mov      eax, 8
L_test_providers_install_ready:
    mov      dword ptr [rsp + 80], eax
    xor      r15d, r15d
L_do_providers_install_ready:
    mov      rcx, qword ptr [rsp + 112]
    mov      rdx, rsi
    mov      r8, qword ptr [rsp + 72]
    call     providers_install_ready
    mov      bl, 1
    test     al, al
    je       L_test_service_wait_state_servi_2
    xor      edi, 4
    or       r14d, edi
    sete     r14b
    jne      L_do_pending_path
    ; Pulsarr's installer gives up with error 5 when its service is still shutting down, so stop the service and
    ; wait until Windows reports it stopped before running Setup.
    lea      rcx, [s_pulsarr]
    call     service_stop
    test     eax, eax
    je       L_do_service_wait_state
    lea      r8, [s_the_application_s_windows_service_could_not_be]
    mov      r15, qword ptr [rsp + 17656]
    mov      rcx, r15
    mov      edx, 1
    mov      r9d, eax
    call     err_set
L_test_service_wait_state_servi:
    xor      edi, edi
    xor      r14d, r14d
    jmp      L_next_6
L_test_service_wait_state_servi_2:
    xor      edi, edi
    xor      r14d, r14d
L_test_service_wait_state_servi_3:
    mov      r15, qword ptr [rsp + 17656]
    jmp      L_branch_4
L_do_service_wait_state:
    lea      rcx, [s_pulsarr]
    mov      edx, 1
    mov      r8d, 60000
    mov      r9d, 250
    call     service_wait_state
    test     al, al
    je       L_do_err_set_5
L_do_pending_path:
    lea      rdi, [rsp + 13440]
    mov      ecx, ebp
    mov      rdx, rdi
    call     pending_path
    lea      rsi, [rsp + 11392]
    mov      edx, 1024
    mov      rcx, rsi
    mov      r8, rdi
    call     path_dirname
    lea      rdi, [rsp + 2712]
    mov      rcx, rdi
    call     sb_init
    lea      rdx, [s_version_3]
    mov      rcx, rdi
    call     sb_append
    add      r13, 200
    mov      rcx, rdi
    mov      rdx, r13
    call     json_write_string
    lea      rdx, [s_installerpath_2]
    mov      rcx, rdi
    call     sb_append
    lea      rdx, [rsp + 15488]
    mov      rcx, rdi
    call     json_write_string
    lea      rdx, [s_punctuation_6]
    mov      rcx, rdi
    call     sb_append
    mov      rcx, qword ptr [rdi]
    lea      rdx, [rsp + 152]
    call     wide_to_utf8
    mov      rdi, rax
    mov      rcx, rsi
    call     dir_create
    test     al, al
    je       L_do_xfree_2
    mov      r8, qword ptr [rsp + 152]
    lea      rcx, [rsp + 13440]
    mov      rdx, rdi
    call     file_write_all
    mov      esi, eax
    mov      rcx, rdi
    call     xfree
    lea      rdi, [rsp + 2712]
    mov      rcx, rdi
    call     sb_free
    test     sil, sil
    je       L_next_4
    mov      rsi, rdi
    mov      rcx, qword ptr [rsp + 17648]
    lea      rax, [rsp + 128]
    mov      dword ptr [rax], 0
    mov      qword ptr [rsp + 48], rax
    mov      dword ptr [rsp + 40], 900000
    mov      qword ptr [rsp + 32], 0
    lea      rdx, [rsp + 15488]
    lea      r8, [rsp + 4760]
    mov      r9d, dword ptr [rsp + 80]
    call     proc_install
    mov      edi, eax
    ; SABnzbd's setup stops the service itself.
    cmp      eax, 1
    setne    al
    and      r15b, al
    or       r14b, r15b
    cmp      edi, 2
    jne      L_do_DeleteFileW
    ; The record stays in place across restarts until the new version is verified.
    lea      r8, [s_the_installer_is_still_running_after_fifteen_mi]
    mov      r15, qword ptr [rsp + 17656]
    mov      rcx, r15
    mov      edx, 1
    call     err_set
    mov      dil, 1
    jmp      L_next_6
L_do_xfree_2:
    mov      rcx, rdi
    call     xfree
    lea      rcx, [rsp + 2712]
    call     sb_free
L_next_4:
    lea      r8, [s_the_installer_record_could_not_be_written]
    mov      r15, qword ptr [rsp + 17656]
    mov      rcx, r15
    mov      edx, 5
L_do_err_set_4:
    call     err_set
L_next_5:
    xor      edi, edi
L_next_6:
    xor      ebx, ebx
L_branch_4:
    mov      rcx, qword ptr [rsp + 64]
    jmp      L_do_providers_finish_service
L_do_err_set_5:
    lea      r8, [s_the_application_s_windows_service_did_not_finis]
    mov      r15, qword ptr [rsp + 17656]
    mov      rcx, r15
    mov      edx, 1
    call     err_set
    mov      r14b, 1
    jmp      L_next_5
L_do_DeleteFileW:
    ; A completed installer can be retried after a reported error, and one that never started changed nothing.
    lea      rcx, [rsp + 13440]
    call     qword ptr [__imp_DeleteFileW]
    test     edi, edi
    je       L_test_exit_code_0_exit_code_30
    lea      r8, [s_windows_could_not_start_the_installer]
    mov      r15, qword ptr [rsp + 17656]
    mov      rcx, r15
    mov      edx, 6
    jmp      L_do_err_set_4
L_test_exit_code_0_exit_code_30:
    mov      r9d, dword ptr [rsp + 128]
    test     r9d, r9d
    je       L_do_find_installation
    cmp      r9d, 3010
    jne      L_do_err_set_6
L_do_find_installation:
    mov      dword ptr [rsp + 124], -1
    mov      ecx, ebp
    mov      rdx, qword ptr [rsp + 88]
    mov      r8, qword ptr [rsp + 17656]
    call     find_installation
    test     eax, eax
    js       L_branch_6
    je       L_next_7
    lea      r8, [rsp + 124]
    mov      rcx, qword ptr [rsp + 88]
    mov      rdx, r13
    mov      r9, qword ptr [rsp + 17656]
    call     compare_versions
    test     al, al
    je       L_branch_6
    cmp      dword ptr [rsp + 124], 0
    js       L_next_7
    cmp      dword ptr [rsp + 128], 3010
    jne      L_do_is_expected_process_running
    mov      rax, qword ptr [rsp + 72]
    mov      dword ptr [rax + 4], 9
    cmp      qword ptr [rsp + 96], 0
    je       L_branch_5
    mov      rax, qword ptr [rsp + 72]
    lea      rcx, [rax + 8]
    mov      edx, 96
    mov      r8, qword ptr [rsp + 88]
    call     str_copy
L_branch_5:
    mov      rax, qword ptr [rsp + 72]
    lea      rcx, [rax + 392]
    lea      r8, [s_the_new_version_is_installed_windows_reports_th]
    jmp      L_do_str_copy
L_branch_6:
    xor      edi, edi
    jmp      L_set_service_name_2
L_do_err_set_6:
    lea      r8, [s_the_official_installer_returned_error_lu_check]
    mov      r15, qword ptr [rsp + 17656]
    mov      rcx, r15
    mov      edx, 1
    call     err_set
    jmp      L_next_5
L_next_7:
    mov      rax, qword ptr [rsp + 72]
    mov      dword ptr [rax + 4], 8
    lea      rcx, [rax + 392]
    lea      r8, [s_the_installer_finished_but_windows_did_not_repo]
L_do_str_copy:
    mov      edx, 1024
    call     str_copy
    xor      edi, edi
    jmp      L_test_service_wait_state_servi_3
L_do_is_expected_process_running:
    mov      rdi, qword ptr [rsp + 136]
    test     rdi, rdi
    je       L_branch_7
    mov      rdx, qword ptr [rsp + 96]
    add      rdx, 192
    mov      rcx, r12
    mov      r15, rdx
    call     is_expected_process_running
    test     al, al
    jne      L_set_appeared
    lea      rcx, [rsp + 2200]
    mov      r8d, 512
    xor      edx, edx
    call     fill_bytes
    mov      edx, 1024
    mov      rcx, rsi
    mov      r8, r15
    call     path_dirname
    mov      r9d, dword ptr [rsp + 132]
    dec      r9d
    add      rdi, 8
    mov      rcx, qword ptr [rsp + 144]
    lea      rax, [rsp + 2200]
    mov      qword ptr [rsp + 40], rax
    mov      qword ptr [rsp + 32], rsi
    mov      qword ptr [rsp + 48], 256
    mov      rdx, r15
    mov      r8, rdi
    call     proc_restart
    test     al, al
    je       L_do_str_fmt
L_set_appeared:
    mov      esi, -1
    mov      rdi, qword ptr [__imp_Sleep]
L_do_is_expected_process_running_2:
    mov      rcx, r12
    mov      rdx, r15
    call     is_expected_process_running
    test     al, al
    jne      L_do_Sleep
    mov      ecx, 500
    call     rdi
    ; Give the restarted app a few seconds to appear (for example via the task fallback) and stay running.
    inc      esi
    cmp      esi, 8
    jbe      L_do_is_expected_process_running_2
    jmp      L_do_str_copy_3
L_branch_7:
    mov      rax, qword ptr [rsp + 72]
    mov      dword ptr [rax + 4], 5
    cmp      qword ptr [rsp + 96], 0
    jne      L_do_str_copy_2
    jmp      L_branch_8
L_do_Sleep:
    mov      ecx, 3000
    call     qword ptr [__imp_Sleep]
    mov      rcx, r12
    mov      rdx, r15
    call     is_expected_process_running
    test     al, al
    je       L_do_str_copy_3
    mov      rax, qword ptr [rsp + 72]
    mov      dword ptr [rax + 4], 5
L_do_str_copy_2:
    mov      rax, qword ptr [rsp + 72]
    lea      rcx, [rax + 8]
    mov      edx, 96
    mov      r8, qword ptr [rsp + 88]
    call     str_copy
L_branch_8:
    mov      rax, qword ptr [rsp + 72]
    lea      rcx, [rax + 392]
    lea      r8, [s_the_new_installed_version_was_verified_previous]
    jmp      L_do_str_copy
L_do_str_copy_3:
    mov      rsi, qword ptr [rsp + 72]
    mov      dword ptr [rsi + 4], 8
    lea      rcx, [rsi + 8]
    mov      edx, 96
    mov      r8, qword ptr [rsp + 88]
    call     str_copy
    lea      rcx, [rsi + 392]
    lea      r8, [s_the_new_version_installed_but_the_previously_ru]
    jmp      L_do_str_copy
L_do_str_fmt:
    cmp      word ptr [rsp + 2200], 0
    je       L_do_str_copy_4
    lea      r8, [s_update_installed_windows_could_not_restart_the]
    lea      rcx, [rsp + 152]
    lea      r9, [rsp + 2200]
    mov      edx, 1024
    call     str_fmt
    jmp      L_do_str_copy_5
L_finish:
    mov      rcx, qword ptr [rsp + 17536]
    xor      rcx, rsp
    call     check_stack_cookie
L_do_str_copy_4:
    lea      r8, [s_update_installed_windows_could_not_restart_the_2]
    lea      rcx, [rsp + 152]
    mov      edx, 1024
    call     str_copy
L_do_str_copy_5:
    mov      rsi, qword ptr [rsp + 72]
    mov      dword ptr [rsi + 4], 8
    lea      rcx, [rsi + 8]
    mov      edx, 96
    mov      r8, qword ptr [rsp + 88]
    call     str_copy
    lea      rcx, [rsi + 392]
    lea      r8, [rsp + 152]
    jmp      L_do_str_copy
install_windows ENDP

; download(Providers *providers, ApplicationId id, const wchar_t *address, const wchar_t *file, Err *err) ->
; bool
download PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 4376
    movaps   xmmword ptr [rsp + 4352], xmm6
    .savexmm128 xmm6, 4352
    .endprolog
    mov      r14, r9
    mov      rdi, r8
    mov      r15, rcx
    mov      r8, qword ptr [rsp + 4480]
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 4344], rax
    mov      ecx, edx
    mov      rdx, rdi
    call     validate_download_url
    xor      esi, esi
    mov      ebx, 0
    test     al, al
    je       L_branch_2
    mov      ecx, URL_BYTES
    call     xalloc
    mov      qword ptr [rsp + 48], rax
    mov      ecx, URL_BYTES
    call     xalloc
    mov      rbx, rax
    mov      ecx, 4168
    call     xalloc
    mov      r12, rax
    call     qword ptr [__imp_GetTickCount64]
    mov      rbp, rax
    add      rbp, 600000
    mov      edx, URL_CHARS
    mov      rcx, r12
    mov      r8, rdi
    call     str_copy
    mov      qword ptr [rsp + 32], rbx
    add      rbx, 544
    mov      qword ptr [rsp + 56], rbx
    xorps    xmm6, xmm6
    lea      rdi, [rsp + 144]
    mov      qword ptr [rsp + 40], 0
L_next:
    movaps   xmmword ptr [rsp + 112], xmm6
    movaps   xmmword ptr [rsp + 96], xmm6
    movaps   xmmword ptr [rsp + 80], xmm6
    movaps   xmmword ptr [rsp + 64], xmm6
    mov      qword ptr [rsp + 72], r12
    mov      dword ptr [rsp + 104], 30000
    mov      qword ptr [rsp + 112], r14
    mov      byte ptr [rsp + 120], 1
    mov      qword ptr [rsp + 128], 59682F00h
    mov      qword ptr [rsp + 136], rbp
    mov      rcx, qword ptr [r15 + 8]
    lea      rdx, [rsp + 64]
    mov      r8, rdi
    call     qword ptr [r15]
    cmp      eax, 3
    je       L_test_status_http_e_too_large
    mov      ebx, eax
    mov      ecx, eax
    mov      rdx, qword ptr [rsp + 4480]
    call     http_check
    mov      r13b, 1
    test     al, al
    je       L_do_http_response_free
    mov      ecx, dword ptr [rsp + 144]
    lea      eax, [rcx - 300]
    cmp      eax, 99
    ja       L_do_require_success
    cmp      word ptr [rsp + 148], 0
    je       L_test_response_location_0
    mov      rcx, r12
    mov      rdx, qword ptr [rsp + 48]
    call     url_parse
    test     al, al
    je       L_branch
    mov      rcx, qword ptr [rsp + 48]
    lea      rdx, [rsp + 148]
    mov      r8, qword ptr [rsp + 32]
    call     url_resolve
    test     al, al
    je       L_branch
    mov      rcx, qword ptr [rsp + 32]
    lea      rdx, [s_https]
    call     wide_compare
    test     eax, eax
    jne      L_branch
    mov      rax, qword ptr [rsp + 32]
    cmp      word ptr [rax + 32], 0
    je       L_do_wide_compare
L_branch:
    mov      rcx, qword ptr [rsp + 4480]
    mov      edx, 1
    lea      r8, [s_the_publisher_redirected_the_download_to_an_uns]
    jmp      L_do_err_set
L_do_require_success:
    mov      rdx, qword ptr [rsp + 4480]
    call     require_success
    mov      qword ptr [rsp + 40], rax
    jmp      L_do_http_response_free
L_test_response_location_0:
    mov      rcx, qword ptr [rsp + 4480]
    mov      edx, 1
    lea      r8, [s_the_download_redirect_had_no_destination]
L_do_err_set:
    call     err_set
L_do_http_response_free:
    test     ebx, ebx
    jne      L_loop_int_redirects_0_redirect
    mov      rcx, rdi
    call     http_response_free
L_loop_int_redirects_0_redirect:
    cmp      esi, 5
    lea      eax, [rsi + 1]
    setae    cl
    or       cl, r13b
    mov      esi, eax
    je       L_next
    jmp      L_test_finished
L_do_wide_compare:
    mov      rcx, qword ptr [rsp + 56]
    lea      rdx, [s_downloads_plex_tv]
    call     wide_compare
    test     eax, eax
    je       L_do_url_format
    mov      rcx, qword ptr [rsp + 56]
    lea      rdx, [s_githubusercontent_com]
    call     str_iends
    test     al, al
    je       L_branch
L_do_url_format:
    mov      r8d, URL_CHARS
    mov      rcx, qword ptr [rsp + 32]
    mov      rdx, r12
    call     url_format
    xor      r13d, r13d
    jmp      L_do_http_response_free
L_test_status_http_e_too_large:
    lea      r8, [s_the_installer_exceeded_the_download_size_limit]
    jmp      L_do_err_set_2
L_test_finished:
    test     r13b, r13b
    jne      L_do_xfree
    lea      r8, [s_the_download_exceeded_the_redirect_limit]
L_do_err_set_2:
    mov      rcx, qword ptr [rsp + 4480]
    mov      edx, 1
    call     err_set
L_do_xfree:
    mov      rbx, qword ptr [rsp + 40]
    mov      rcx, r12
    call     xfree
    mov      rcx, qword ptr [rsp + 48]
    call     xfree
    mov      rcx, qword ptr [rsp + 32]
    call     xfree
L_branch_2:
    mov      rax, qword ptr [rsp + 4344]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    and      bl, 1
    mov      eax, ebx
    movaps   xmm6, xmmword ptr [rsp + 4352]
    add      rsp, 4376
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
    mov      rcx, qword ptr [rsp + 4344]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
download ENDP

; verify_download(ApplicationId id, const wchar_t *file, const wchar_t *expected, Err *err) -> bool
verify_download PROC PRIVATE FRAME
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 712
    .endprolog
    mov      rsi, r9
    mov      rbx, r8
    mov      rdi, rdx
    mov      ebp, ecx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 704], rax
    xor      edx, edx
    test     ecx, ecx
    setne    dl
    lea      r8, [rsp + 544]
    mov      r9d, 80
    mov      rcx, rdi
    call     file_hash
    test     al, al
    je       L_branch
    lea      rcx, [rsp + 544]
    mov      rdx, rbx
    call     str_ieq
    test     al, al
    je       L_next
    mov      bl, 1
    test     ebp, ebp
    ; Plex's feed provides SHA-1 only. Also require a trusted Authenticode chain and Plex publisher.
    jne      L_branch_2
    lea      rdx, [rsp + 32]
    mov      r8d, 256
    mov      rcx, rdi
    call     file_signature_trusted
    test     al, al
    je       L_branch_3
    lea      rdx, [s_plex_inc]
    lea      rcx, [rsp + 32]
    call     wide_compare
    test     eax, eax
    je       L_branch_2
    lea      rdx, [s_plex_inc_2]
    lea      rcx, [rsp + 32]
    call     wide_compare
    test     eax, eax
    je       L_branch_2
    lea      rdx, [s_plex_inc_3]
    lea      rcx, [rsp + 32]
    call     wide_compare
    test     eax, eax
    je       L_branch_2
    lea      r8, [s_the_installer_signature_was_not_issued_to_the_e]
    jmp      L_next_2
L_branch:
    lea      r8, [s_the_download_could_not_be_read]
    mov      rcx, rsi
    mov      edx, 6
    jmp      L_do_err_set
L_next:
    lea      r8, [s_the_downloaded_installer_did_not_match_the_offi]
L_next_2:
    mov      rcx, rsi
    mov      edx, 1
L_do_err_set:
    call     err_set
    mov      ebx, eax
L_branch_2:
    mov      rax, qword ptr [rsp + 704]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, ebx
    add      rsp, 712
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    ret
L_branch_3:
    lea      r8, [s_the_plex_installer_did_not_pass_windows_signatu]
    jmp      L_next_2
L_cookie_error:
    mov      rcx, qword ptr [rsp + 704]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
verify_download ENDP

; get_running_application(const wchar_t *name, const wchar_t *executable, wchar_t ***arguments, int *count,
; HANDLE *restart_token, Err *err) -> bool
get_running_application PROC PRIVATE FRAME
    push_nv  r15
    push_nv  r14
    push_nv  r13
    push_nv  r12
    push_nv  rsi
    push_nv  rdi
    push_nv  rbp
    push_nv  rbx
    frame_space 2120
    .endprolog
    mov      rdi, r9
    mov      rbx, r8
    mov      r14, rdx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2112], rax
    mov      qword ptr [r8], 0
    mov      dword ptr [r9], 0
    lea      rdx, [rsp + 2104]
    mov      r8d, 2
    call     proc_find
    test     eax, eax
    je       L_test_matches_0_2
    mov      rsi, qword ptr [rsp + 2232]
    cmp      eax, 2
    jl       L_do_proc_image_path
    lea      r8, [s_multiple_application_instances_are_running_auto]
L_test_matches_0:
    mov      rcx, rsi
    mov      edx, 1
    jmp      L_do_err_set
L_test_matches_0_2:
    mov      sil, 1
    jmp      L_branch
L_do_proc_image_path:
    mov      ecx, dword ptr [rsp + 2104]
    lea      rdx, [rsp + 56]
    mov      r8d, 1024
    call     proc_image_path
    test     al, al
    je       L_test_proc_image_path_ids_0_pa
    lea      rcx, [rsp + 56]
    mov      rdx, r14
    call     str_ieq
    test     al, al
    je       L_branch_2
    mov      r14, qword ptr [rsp + 2224]
    mov      ecx, dword ptr [rsp + 2104]
    call     proc_restart_token
    mov      qword ptr [r14], rax
    test     rax, rax
    je       L_do_GetLastError
    ; Keep custom config paths intact. Only restart when all options can be restored.
    lea      rdx, [rsp + 48]
    mov      qword ptr [rdx], 0
    mov      ecx, dword ptr [rsp + 2104]
    call     proc_command_line
    test     al, al
    jne      L_do_str_blank
    mov      ecx, dword ptr [rsp + 2104]
    lea      rdx, [rsp + 48]
    call     proc_wmi_command_line
    test     al, al
    je       L_do_xfree
L_do_str_blank:
    mov      rcx, qword ptr [rsp + 48]
    call     str_blank
    test     al, al
    je       L_do_proc_split_command_line
L_do_xfree:
    mov      rcx, qword ptr [rsp + 48]
    call     xfree
    lea      r8, [s_the_running_application_s_launch_options_could]
    jmp      L_test_matches_0
L_test_proc_image_path_ids_0_pa:
    lea      r8, [s_the_running_application_could_not_be_inspected]
    mov      rcx, rsi
    mov      edx, 6
L_do_err_set:
    call     err_set
L_next:
    mov      esi, eax
L_branch:
    mov      rax, qword ptr [rsp + 2112]
    xor      rax, rsp
    mov      rcx, qword ptr [stack_cookie]
    cmp      rcx, rax
    jne      L_cookie_error
    mov      eax, esi
    add      rsp, 2120
    pop      rbx
    pop      rbp
    pop      rdi
    pop      rsi
    pop      r12
    pop      r13
    pop      r14
    pop      r15
    ret
L_branch_2:
    lea      r8, [s_the_running_application_does_not_match_its_wind]
    jmp      L_test_matches_0
L_do_GetLastError:
    call     qword ptr [__imp_GetLastError]
    test     eax, eax
    je       L_branch_4
    lea      r8, [s_the_app_cannot_be_restarted_as_a_standard_user]
    mov      rcx, rsi
    mov      edx, 1
    mov      r9d, eax
    call     err_set
    jmp      L_next
L_do_proc_split_command_line:
    lea      rdx, [rsp + 44]
    mov      dword ptr [rdx], 0
    mov      rcx, qword ptr [rsp + 48]
    call     proc_split_command_line
    test     rax, rax
    je       L_do_err_set_3
    mov      r14, rax
    mov      r15d, dword ptr [rsp + 44]
    cmp      r15d, 2
    jl       L_branch_3
    mov      ebp, 2
L_do_wide_compare:
    mov      r12, qword ptr [r14 + 8*rbp - 8]
    mov      rcx, r12
    lea      rdx, [s_f]
    call     wide_compare
    test     eax, eax
    je       L_do_path_is_absolute
    mov      rcx, r12
    lea      rdx, [s_config_file]
    call     wide_compare
    test     eax, eax
    jne      L_do_wide_ncompare
L_do_path_is_absolute:
    movsxd   rax, r15d
    cmp      rbp, rax
    jge      L_do_err_set_2
    mov      rcx, qword ptr [r14 + 8*rbp]
    call     path_is_absolute
    test     al, al
    je       L_do_err_set_2
    mov      r12, qword ptr [r14 + 8*rbp - 8]
L_do_wide_ncompare:
    mov      r8d, 14
    mov      rcx, r12
    lea      rdx, [s_config_file_2]
    call     wide_ncompare
    mov      r13b, 1
    test     eax, eax
    jne      L_loop_int_i_1_i_total_ok_i
    add      r12, 28
    mov      rcx, r12
    call     path_is_absolute
    test     al, al
    jne      L_loop_int_i_1_i_total_ok_i
L_do_err_set_2:
    mov      rcx, rsi
    mov      edx, 1
    lea      r8, [s_the_application_uses_a_relative_configuration_p]
    call     err_set
    mov      r13d, eax
L_loop_int_i_1_i_total_ok_i:
    movsxd   r15, dword ptr [rsp + 44]
    cmp      rbp, r15
    jge      L_test_ok
    inc      rbp
    test     r13b, r13b
    jne      L_do_wide_compare
L_test_ok:
    test     r13b, r13b
    je       L_do_LocalFree
L_branch_3:
    mov      qword ptr [rbx], r14
    mov      dword ptr [rdi], r15d
    mov      sil, 1
    jmp      L_do_xfree_2
L_branch_4:
    lea      r8, [s_the_app_cannot_be_restarted_as_a_standard_user_2]
    jmp      L_test_matches_0
L_do_err_set_3:
    lea      r8, [s_the_application_s_launch_options_could_not_be_r]
    mov      rcx, rsi
    mov      edx, 1
    call     err_set
    jmp      L_next_2
L_do_LocalFree:
    mov      rcx, r14
    call     qword ptr [__imp_LocalFree]
L_next_2:
    xor      esi, esi
L_do_xfree_2:
    mov      rcx, qword ptr [rsp + 48]
    call     xfree
    jmp      L_branch
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2112]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
get_running_application ENDP

; is_expected_process_running(const wchar_t *name, const wchar_t *executable) -> bool
is_expected_process_running PROC PRIVATE FRAME
    push_nv  r14
    push_nv  rsi
    push_nv  rdi
    push_nv  rbx
    frame_space 2344
    .endprolog
    mov      rsi, rdx
    mov      rax, qword ptr [stack_cookie]
    xor      rax, rsp
    mov      qword ptr [rsp + 2336], rax
    lea      rdx, [rsp + 2080]
    mov      ebx, 64
    mov      r8d, 64
    call     proc_find
    test     eax, eax
    jle      L_branch
    cmp      eax, 64
    cmovb    ebx, eax
    xor      r14d, r14d
    lea      rdi, [rsp + 32]
L_do_proc_image_path:
    mov      ecx, dword ptr [rsp + 4*r14 + 2080]
    mov      r8d, 1024
    mov      rdx, rdi
    call     proc_image_path
    test     al, al
    je       L_loop_int_i_0_i_count_i_int
    mov      rcx, rdi
    mov      rdx, rsi
    call     str_ieq
    test     al, al
    jne      L_next
L_loop_int_i_0_i_count_i_int:
    inc      r14
    cmp      rbx, r14
    jne      L_do_proc_image_path
L_branch:
    xor      eax, eax
    jmp      L_branch_2
L_next:
    mov      al, 1
L_branch_2:
    mov      rcx, qword ptr [rsp + 2336]
    xor      rcx, rsp
    mov      rdx, qword ptr [stack_cookie]
    cmp      rdx, rcx
    jne      L_cookie_error
    add      rsp, 2344
    pop      rbx
    pop      rdi
    pop      rsi
    pop      r14
    ret
L_cookie_error:
    mov      rcx, qword ptr [rsp + 2336]
    xor      rcx, rsp
    call     check_stack_cookie
    int      3
is_expected_process_running ENDP

; Parse directly from the input. The output has four signed 32-bit parts.
; A suffix can start with '-' or '+'. Whitespace is allowed only at the ends.
version_parse PROC
    xor      eax, eax
    test     rcx, rcx
    jz       done
    test     rdx, rdx
    jz       done
    pxor     xmm0, xmm0
    movdqu   [rdx], xmm0
    xor      r8d, r8d
skip_space:
    movzx    r10d, word ptr [rcx]
    cmp      r10d, ' '
    je       advance
    lea      r9d, [r10-9]
    cmp      r9d, 4
    ja       prefix
advance:
    add      rcx, 2
    jmp      skip_space
prefix:
    cmp      r10d, 'v'
    jne      first_digit
    add      rcx, 2
first_digit:
    movzx    r10d, word ptr [rcx]
    sub      r10d, '0'
    cmp      r10d, 9
    ja       done
    mov      r9d, r10d
next_digit:
    add      rcx, 2
    movzx    r10d, word ptr [rcx]
    lea      r11d, [r10-'0']
    cmp      r11d, 9
    ja       end_part
    imul     r9d, r9d, 10
    jo       done
    add      r9d, r11d
    jo       done
    jmp      next_digit
end_part:
    mov      [rdx+r8*4], r9d
    inc      r8d
    cmp      r10d, '.'
    jne      end_parts
    cmp      r8d, 4
    jae      done
    add      rcx, 2
    jmp      first_digit
end_parts:
    cmp      r8d, 2
    jb       done
    test     r10d, r10d
    jz       valid
    cmp      r10d, '-'
    je       label_start
    cmp      r10d, '+'
    jne      trailing
label_start:
    movzx    r10d, word ptr [rcx+2]
    add      rcx, 2
    lea      r11d, [r10-'0']
    cmp      r11d, 9
    jbe      label_unit
    or       r10d, 32
    sub      r10d, 'a'
    cmp      r10d, 25
    ja       done
label_unit:
    add      rcx, 2
    movzx    r10d, word ptr [rcx]
    test     r10d, r10d
    jz       valid
    cmp      r10d, '.'
    je       label_unit
    cmp      r10d, '-'
    je       label_unit
    lea      r11d, [r10-'0']
    cmp      r11d, 9
    jbe      label_unit
    mov      r11d, r10d
    or       r11d, 32
    sub      r11d, 'a'
    cmp      r11d, 25
    jbe      label_unit
trailing:
    cmp      r10d, ' '
    je       skip_trailing
    sub      r10d, 9
    cmp      r10d, 4
    ja       done
skip_trailing:
    add      rcx, 2
    movzx    r10d, word ptr [rcx]
    test     r10d, r10d
    jnz      trailing
valid:
    mov      eax, 1
done:
    ret
version_parse ENDP

END
