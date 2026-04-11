#!/bin/sh

. /lib/functions.sh
. /usr/share/libubox/jshn.sh

DETECT_SCRIPT="/usr/sbin/campus_portal_detect.sh"
HISTORY_FILE="/tmp/campus_portal_login_history.log"
HISTORY_TMP="/tmp/campus_portal_login_history.log.tmp"
LOG_FILE="/tmp/campus_portal.log"
LOG_TMP="/tmp/campus_portal.log.tmp"
STATE_FILE="/tmp/campus_portal_state.json"
STATE_TMP="/tmp/campus_portal_state.json.tmp"

ENABLED=1
GATEWAY="http://10.22.245.1:801"
LOGIN_API_PATH="/eportal/portal/login"
ONLINE_API_PATH="/eportal/portal/online_list"
ACCOUNT=""
PASSWORD=""
CLIENT_IP=""
CLIENT_IPV6=""
CLIENT_MAC=""
PROGRAM_INDEX="ncVFE21678594699"
PAGE_INDEX="E9c9Ye1683864938"
LOGIN_METHOD="1"
TERMINAL_TYPE="1"
LANG_CODE="zh-cn"
JS_VERSION="4.2.1"
CHECK_URL="cn.bing.com"
CHECK_TIMEOUT="5"
CHECK_INTERVAL="5"

LOGIN_STATE="unknown"
INTERNET_CHECK="unknown"
LAST_CHECK_HTTP="ping_unknown"
LAST_CHECK_DETAIL=""
LAST_CHECK_TARGET="cn.bing.com"
LAST_CHECK_TIME=""
LAST_ACTION="none"
LAST_ACTION_TIME=""
LAST_MESSAGE="starting"
ACCOUNT_MASKED=""
DETECTED_IFACE=""

log() {
	local message="$*"

	logger -t campus-portal "$message"

	{
		if [ -f "$LOG_FILE" ]; then
			tail -n 499 "$LOG_FILE" 2>/dev/null || true
		fi
		printf '%s %s\n' "$(now_human)" "$message"
	} >"$LOG_TMP"

	mv "$LOG_TMP" "$LOG_FILE"
}

now_human() {
	date "+%Y-%m-%d %H:%M:%S"
}

sanitize_int() {
	local value="$1"
	local fallback="$2"
	case "$value" in
	''|*[!0-9]*)
		echo "$fallback"
		;;
	*)
		if [ "$value" -gt 0 ]; then
			echo "$value"
		else
			echo "$fallback"
		fi
		;;
	esac
}

mask_account() {
	local acc="$1"
	local len

	len="${#acc}"
	if [ "$len" -le 4 ]; then
		printf '****'
		return
	fi

	printf '%s****' "${acc%????}"
}

normalize_api_path() {
	local p="$1"
	[ -z "$p" ] && p="/"
	case "$p" in
	/*) printf '%s' "$p" ;;
	*) printf '/%s' "$p" ;;
	esac
}

join_url() {
	local base="$1"
	local path="$2"
	printf '%s%s' "${base%/}" "$(normalize_api_path "$path")"
}

extract_host_root() {
	printf '%s' "$GATEWAY" | sed -n 's#^\(https\?://[^/]*\).*$#\1/#p'
}

extract_jsonp() {
	local body="$1"
	body="${body#*\(}"
	body="${body%)}"
	body="${body%;}"
	printf '%s' "$body"
}

is_success_json() {
	local json="$1"
	printf '%s' "$json" | grep -Eq '"result"[[:space:]]*:[[:space:]]*(1|"ok")|"code"[[:space:]]*:[[:space:]]*(1|"ok")'
}

is_online_json() {
	local json="$1"
	printf '%s' "$json" | grep -Eq '"result"[[:space:]]*:[[:space:]]*(1|"ok")'
}

is_empty_client_ip() {
	case "$1" in
	''|'10.25.57.76') return 0 ;;
	*) return 1 ;;
	esac
}

is_empty_client_mac() {
	case "$1" in
	''|'000000000000') return 0 ;;
	*) return 1 ;;
	esac
}

extract_ping_target() {
	local target="$CHECK_URL"

	target="${target#*://}"
	target="${target%%/*}"
	target="${target%%:*}"

	[ -n "$target" ] || target="cn.bing.com"
	printf '%s' "$target"
}

refresh_client_identity() {
	local line=""
	local key=""
	local value=""
	local detected_ip=""
	local detected_mac=""
	local detected_iface=""
	local output=""

	[ -x "$DETECT_SCRIPT" ] || return 0

	output="$("$DETECT_SCRIPT" 2>/dev/null)" || return 0

	for line in $output; do
		key="${line%%=*}"
		value="${line#*=}"

		case "$key" in
		iface) detected_iface="$value" ;;
		ip) detected_ip="$value" ;;
		mac) detected_mac="$value" ;;
		esac
	done

	DETECTED_IFACE="$detected_iface"

	if is_empty_client_ip "$CLIENT_IP"; then
		CLIENT_IP="$detected_ip"
	fi

	if is_empty_client_mac "$CLIENT_MAC"; then
		CLIENT_MAC="$detected_mac"
	fi
}

record_success_login() {
	local record_time=""
	local record_account=""
	local record_iface=""
	local record_ip=""
	local record_mac=""
	local record_gateway=""

	record_time="$(now_human)"
	record_account="${ACCOUNT_MASKED:-}"
	record_iface="${DETECTED_IFACE:-}"
	record_ip="${CLIENT_IP:-}"
	record_mac="${CLIENT_MAC:-}"
	record_gateway="${GATEWAY:-}"

	[ -n "$record_account" ] || record_account="-"
	[ -n "$record_iface" ] || record_iface="-"
	[ -n "$record_ip" ] || record_ip="-"
	[ -n "$record_mac" ] || record_mac="-"
	[ -n "$record_gateway" ] || record_gateway="-"

	{
		if [ -f "$HISTORY_FILE" ]; then
			tail -n 4 "$HISTORY_FILE" 2>/dev/null || true
		fi
		printf '%s|%s|%s|%s|%s|%s\n' \
			"$record_time" \
			"$record_account" \
			"$record_iface" \
			"$record_ip" \
			"$record_mac" \
			"$record_gateway"
	} >"$HISTORY_TMP"

	mv "$HISTORY_TMP" "$HISTORY_FILE"
	log "login history appended: account=$record_account iface=$record_iface ip=$record_ip mac=$record_mac gateway=$record_gateway"
}

verify_portal_online_after_login() {
	local try=1

	while [ "$try" -le 3 ]; do
		if check_portal_online; then
			return 0
		fi

		sleep 1
		try=$((try + 1))
	done

	return 1
}

write_state() {
	json_init
	json_add_string timestamp "$(now_human)"
	json_add_string service_enabled "$ENABLED"
	json_add_string login_state "$LOGIN_STATE"
	json_add_string internet_check "$INTERNET_CHECK"
	json_add_string last_check_http "$LAST_CHECK_HTTP"
	json_add_string last_check_detail "$LAST_CHECK_DETAIL"
	json_add_string last_check_target "$LAST_CHECK_TARGET"
	json_add_string last_check_time "$LAST_CHECK_TIME"
	json_add_string last_action "$LAST_ACTION"
	json_add_string last_action_time "$LAST_ACTION_TIME"
	json_add_string last_message "$LAST_MESSAGE"
	json_add_string account_masked "$ACCOUNT_MASKED"
	json_add_string detected_iface "$DETECTED_IFACE"
	json_add_string resolved_client_ip "$CLIENT_IP"
	json_add_string resolved_client_mac "$CLIENT_MAC"
	json_dump >"$STATE_TMP"
	mv "$STATE_TMP" "$STATE_FILE"
}

load_cfg() {
	config_load campus_portal || return 1

	config_get_bool ENABLED main enabled 1
	config_get GATEWAY main gateway "http://10.22.245.1:801"
	config_get LOGIN_API_PATH main login_api "/eportal/portal/login"
	config_get ONLINE_API_PATH main online_api "/eportal/portal/online_list"
	config_get ACCOUNT main account ""
	config_get PASSWORD main password ""
	config_get CLIENT_IP main client_ip ""
	config_get CLIENT_IPV6 main client_ipv6 ""
	config_get CLIENT_MAC main client_mac ""
	config_get PROGRAM_INDEX main program_index "ncVFE21678594699"
	config_get PAGE_INDEX main page_index "E9c9Ye1683864938"
	config_get LOGIN_METHOD main login_method "1"
	config_get TERMINAL_TYPE main terminal_type "1"
	config_get LANG_CODE main lang "zh-cn"
	config_get JS_VERSION main js_version "4.2.1"
	config_get CHECK_URL main check_url "cn.bing.com"
	config_get CHECK_TIMEOUT main check_timeout "5"
	config_get CHECK_INTERVAL main check_interval "5"

	GATEWAY="${GATEWAY%/}"
	LOGIN_API_PATH="$(normalize_api_path "$LOGIN_API_PATH")"
	ONLINE_API_PATH="$(normalize_api_path "$ONLINE_API_PATH")"
	CHECK_TIMEOUT="$(sanitize_int "$CHECK_TIMEOUT" 5)"
	CHECK_INTERVAL="$(sanitize_int "$CHECK_INTERVAL" 5)"
	LAST_CHECK_TARGET="$(extract_ping_target)"

	CLIENT_MAC="$(printf '%s' "$CLIENT_MAC" | tr '[:lower:]' '[:upper:]' | tr -d ':-')"
	ACCOUNT_MASKED="$(mask_account "$ACCOUNT")"
	refresh_client_identity

	return 0
}

check_connectivity() {
	local output=""
	local detail=""

	output="$(ping -c 1 -W "$CHECK_TIMEOUT" "$LAST_CHECK_TARGET" 2>&1)"
	if [ $? -eq 0 ]; then
		detail="$(printf '%s\n' "$output" | sed -n 's/.*time=\([0-9.]*\).*/\1 ms/p' | head -n 1)"
		[ -n "$detail" ] || detail="pong"
		LAST_CHECK_HTTP="ping_ok"
		LAST_CHECK_DETAIL="$detail"
		return 0
	fi

	LAST_CHECK_HTTP="ping_fail"
	LAST_CHECK_DETAIL="$(printf '%s\n' "$output" | tail -n 1 | tr -d '\r')"
	[ -n "$LAST_CHECK_DETAIL" ] || LAST_CHECK_DETAIL="ping failed"
	return 1
}

check_portal_online() {
	local callback
	local api
	local ip64
	local ipv664
	local response
	local json

	[ -n "$CLIENT_IP" ] || return 1

	callback="dr$(date +%s)$$"
	api="$(join_url "$GATEWAY" "$ONLINE_API_PATH")"
	ip64="$(printf '%s' "$CLIENT_IP" | base64 | tr -d '\r\n')"
	ipv664="$(printf '%s' "$CLIENT_IPV6" | base64 | tr -d '\r\n')"

	response="$(curl -L -s --get \
		--connect-timeout "$CHECK_TIMEOUT" \
		--max-time "$CHECK_TIMEOUT" \
		"$api" \
		--data-urlencode "callback=$callback" \
		--data-urlencode "user_account=" \
		--data-urlencode "user_password=123" \
		--data-urlencode "wlan_user_mac=$CLIENT_MAC" \
		--data-urlencode "wlan_user_ip=$ip64" \
		--data-urlencode "wlan_user_ipv6=$ipv664" \
		--data-urlencode "jsVersion=$JS_VERSION" \
		--data-urlencode "v=$(date +%s)" 2>/dev/null)"

	[ -z "$response" ] && return 1

	json="$(extract_jsonp "$response")"
	is_online_json "$json"
}

do_portal_login() {
	local callback
	local api
	local referer
	local response
	local json

	[ -n "$CLIENT_IP" ] || return 1

	callback="dr$(date +%s)$$"
	api="$(join_url "$GATEWAY" "$LOGIN_API_PATH")"
	referer="$(extract_host_root)"
	[ -z "$referer" ] && referer="$GATEWAY/"

	response="$(curl -L -s --get \
		--connect-timeout "$CHECK_TIMEOUT" \
		--max-time "$CHECK_TIMEOUT" \
		"$api" \
		-H "Accept: */*" \
		-H "User-Agent: openwrt-campus-portal/1.0" \
		-H "Referer: $referer" \
		--data-urlencode "callback=$callback" \
		--data-urlencode "login_method=$LOGIN_METHOD" \
		--data-urlencode "user_account=$ACCOUNT" \
		--data-urlencode "user_password=$PASSWORD" \
		--data-urlencode "wlan_user_ip=$CLIENT_IP" \
		--data-urlencode "wlan_user_ipv6=$CLIENT_IPV6" \
		--data-urlencode "wlan_user_mac=$CLIENT_MAC" \
		--data-urlencode "wlan_ac_ip=" \
		--data-urlencode "wlan_ac_name=" \
		--data-urlencode "jsVersion=$JS_VERSION" \
		--data-urlencode "terminal_type=$TERMINAL_TYPE" \
		--data-urlencode "lang=$LANG_CODE" \
		--data-urlencode "program_index=$PROGRAM_INDEX" \
		--data-urlencode "page_index=$PAGE_INDEX" \
		--data-urlencode "v=$(date +%s)" 2>/dev/null)"

	[ -z "$response" ] && return 1

	json="$(extract_jsonp "$response")"
	is_success_json "$json"
}

handle_exit() {
	LAST_ACTION="stopped"
	LAST_ACTION_TIME="$(now_human)"
	LAST_MESSAGE="daemon_stopped"
	write_state
	exit 0
}

run_once() {
	if ! load_cfg; then
		LAST_CHECK_TIME="$(now_human)"
		LAST_ACTION="error"
		LAST_ACTION_TIME="$LAST_CHECK_TIME"
		LAST_MESSAGE="load_config_failed"
		write_state
		sleep 5
		return
	fi

	LAST_CHECK_TIME="$(now_human)"

	if [ "$ENABLED" -ne 1 ]; then
		LOGIN_STATE="disabled"
		INTERNET_CHECK="skip"
		LAST_ACTION="none"
		LAST_ACTION_TIME="$LAST_CHECK_TIME"
		LAST_MESSAGE="service_disabled"
		log "service disabled"
		write_state
		sleep "$CHECK_INTERVAL"
		return
	fi

	if check_connectivity; then
		LOGIN_STATE="online"
		INTERNET_CHECK="ok"
		LAST_ACTION="none"
		LAST_ACTION_TIME="$LAST_CHECK_TIME"
		LAST_MESSAGE="bing_reachable"
		write_state
		sleep "$CHECK_INTERVAL"
		return
	fi

	INTERNET_CHECK="fail"
	log "ping failed: target=$LAST_CHECK_TARGET detail=$LAST_CHECK_DETAIL"

	if [ -z "$CLIENT_IP" ]; then
		LOGIN_STATE="unknown"
		LAST_ACTION="skip_login"
		LAST_ACTION_TIME="$LAST_CHECK_TIME"
		LAST_MESSAGE="missing_client_ip"
		log "skip login: missing client ip"
		write_state
		sleep "$CHECK_INTERVAL"
		return
	fi

	if check_portal_online; then
		LOGIN_STATE="online"
		LAST_ACTION="none"
		LAST_ACTION_TIME="$LAST_CHECK_TIME"
		LAST_MESSAGE="bing_failed_but_portal_online"
		log "portal online while ping failed"
		write_state
		sleep "$CHECK_INTERVAL"
		return
	fi

	LOGIN_STATE="offline"
	log "portal reported offline, login required"

	if [ -z "$ACCOUNT" ] || [ -z "$PASSWORD" ]; then
		LAST_ACTION="skip_login"
		LAST_ACTION_TIME="$LAST_CHECK_TIME"
		LAST_MESSAGE="missing_account_or_password"
		log "skip login: missing account or password"
		write_state
		sleep "$CHECK_INTERVAL"
		return
	fi

	LAST_ACTION="login_attempt"
	LAST_ACTION_TIME="$(now_human)"
	log "login attempt: iface=$DETECTED_IFACE ip=$CLIENT_IP mac=$CLIENT_MAC"

	if do_portal_login; then
		record_success_login
		log "portal login api returned success"
		if verify_portal_online_after_login; then
			LOGIN_STATE="online"
			LAST_ACTION="login_success"
			LAST_MESSAGE="auto_login_success"
			log "portal login verified online"
		else
			LOGIN_STATE="unknown"
			LAST_ACTION="login_uncertain"
			LAST_MESSAGE="login_success_but_verify_failed"
			log "portal login api succeeded but online verification failed after retries"
		fi
	else
		LAST_ACTION="login_failed"
		LAST_MESSAGE="auto_login_failed"
		log "portal login api failed"
	fi

	write_state
	sleep "$CHECK_INTERVAL"
}

main() {
	if ! command -v curl >/dev/null 2>&1; then
		log "curl not found, daemon exits"
		exit 1
	fi

	if ! command -v ping >/dev/null 2>&1; then
		log "ping not found, daemon exits"
		exit 1
	fi

	trap handle_exit INT TERM
	log "daemon started"
	write_state

	while true; do
		run_once
	done
}

main "$@"
