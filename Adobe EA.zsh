#!/bin/zsh --no-rcs

####################################################################################################
#
# Adobe License and Self Service Status EA
#
####################################################################################################
#
# Description
#
#   Jamf Extension Attribute that reports Adobe Shared Device License status and Adobe Self Service
#   panel/install status.
#
####################################################################################################
#
# HISTORY
#
#   Version 1.0.0, 12.17.2026, Mike Fredette (@beatlemike)
#
####################################################################################################

####################################################################################################
#
# Do The Thing
#
####################################################################################################

xml="/Library/Application Support/Adobe/OOBE/Configs/ServiceConfig.xml"
toolkit="/Library/Application Support/JAMF/ORG/ORG SDL License/adobe-licensing-toolkit"
license="Not Yet Verified"
apps_panel_status="Not Yet Verified"
self_serve_status="Not Yet Verified"
apps_auto_update_status="Not Yet Verified"
beta_apps_status="Not Yet Verified"

# Presence of either folder means the Mac has been provisioned for SDL at some point
if [[ -d "/Library/Application Support/Adobe/OperatingConfigs" || -d "/Library/Application Support/Adobe/SLCache" ]]; then
    license="Unverified (SDL)"
else
    license="Named User License"
fi

# If the Adobe licensing toolkit is present use it to confirm the license is actually active
if [[ -x "$toolkit" ]]; then
    license_output=$("$toolkit" --licenseInformation 2>&1)
    license_exit=$?

    # Only trust the output if the toolkit itself ran cleanly
    if [[ $license_exit -eq 0 ]]; then
        license_count=$(/usr/bin/grep -c '^AppId' <<< "$license_output")
        active_count=$(/usr/bin/grep -c '^NpdId.*(\*)' <<< "$license_output")
        sdl_count=$(/usr/bin/grep -c '^DeploymentMode : NAMED_USER_EDUCATION_LAB' <<< "$license_output")

        if [[ "$license_count" -gt 0 && "$active_count" -gt 0 && "$sdl_count" -gt 0 ]]; then
            license="Licensed (SDL)"
        else
            license="Verification Failed (SDL)"
        fi
    else
        license="Verification Failed (SDL)"
    fi
fi

if [[ -f "$xml" ]]; then
    # Strip all whitespace so pretty-printed (multi-line, indented) configs match the same as compact ones
    xml_flat=$(/usr/bin/tr -d ' \t\n\r' < "$xml")

    # Grabs the specific text immediately following the target keys
    apps_panel=$(/usr/bin/grep -oE "<name>AppsPanel</name><visible>[^<]+" <<< "$xml_flat" | /usr/bin/awk -F'>' '{print $4}')
    self_serve=$(/usr/bin/grep -oE "<name>SelfServeInstalls</name><enabled>[^<]+" <<< "$xml_flat" | /usr/bin/awk -F'>' '{print $4}')
    apps_auto_update=$(/usr/bin/grep -oE "<name>AppsAutoUpdate</name><enabled>[^<]+" <<< "$xml_flat" | /usr/bin/awk -F'>' '{print $4}')
    beta_apps=$(/usr/bin/grep -oE "<name>AppsCategories</name><enabled>[^<]+" <<< "$xml_flat" | /usr/bin/awk -F'>' '{print $4}')

    # Report AppsPanel visibility
    if [[ "$apps_panel" == "false" ]]; then
        apps_panel_status="AppsPanel Hidden"
    elif [[ "$apps_panel" == "true" || -z "$apps_panel" ]]; then
        apps_panel_status="AppsPanel Visible"
    else
        apps_panel_status="AppsPanel Status Unknown"
    fi

    # SelfServeInstalls flag
    if [[ "$self_serve" == "false" ]]; then
        self_serve_status="Self Service Disabled"
    elif [[ "$self_serve" == "true" || -z "$self_serve" ]]; then
        self_serve_status="Self Service Enabled"
    else
        self_serve_status="Self Service Status Unknown"
    fi

    # AppsAutoUpdate flag
    if [[ "$apps_auto_update" == "false" ]]; then
        apps_auto_update_status="AppsAutoUpdate Disabled"
    elif [[ "$apps_auto_update" == "true" || -z "$apps_auto_update" ]]; then
        apps_auto_update_status="AppsAutoUpdate Enabled"
    else
        apps_auto_update_status="AppsAutoUpdate Status Unknown"
    fi

    # beta-apps visibility is gated by AppsCategories' flag
    if [[ "$beta_apps" == "false" ]]; then
        beta_apps_status="Beta Apps Disabled"
    elif [[ "$beta_apps" == "true" || -z "$beta_apps" ]]; then
        beta_apps_status="Beta Apps Enabled"
    else
        beta_apps_status="Beta Apps Status Unknown"
    fi
else
    # No config file - leave these blank so they (and their separators) are omitted from the result
    apps_panel_status=""
    self_serve_status=""
    apps_auto_update_status=""
    beta_apps_status=""
fi

####################################################################################################
#
# Exit
#
####################################################################################################

# Only include parts that actually have a value
result_parts=("$license")
[[ -n "$apps_panel_status" ]] && result_parts+=("$apps_panel_status")
[[ -n "$self_serve_status" ]] && result_parts+=("$self_serve_status")
[[ -n "$apps_auto_update_status" ]] && result_parts+=("$apps_auto_update_status")
[[ -n "$beta_apps_status" ]] && result_parts+=("$beta_apps_status")

echo "<result>${(j: | :)result_parts}</result>"

exit 0