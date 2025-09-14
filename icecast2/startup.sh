#!/bin/sh

env

set -x

# Function to set global configuration values
set_global_value() {
    if [ -n "$1" ] && [ -n "$2" ]; then
        echo "Setting global '$2' to '$1'"
        sed -i "s/<$2>[^<]*<\/$2>/<$2>$1<\/$2>/g" /etc/icecast2/icecast.xml
    else
        echo "Global setting for '$2' is missing, skipping." >&2
    fi
}

# Function to set mount-specific configuration values
set_mount_value() {
    if [ -n "$1" ] && [ -n "$2" ]; then
        echo "Setting mount '$2' to '$1'"
        # Update the first mount block found
        sed -i "0,/<mount[^>]*>/{/<mount[^>]*>/,/<\/mount>/{s/<$2>[^<]*<\/$2>/<$2>$1<\/$2>/}}" /etc/icecast2/icecast.xml
    else
        echo "Mount setting for '$2' is missing, skipping." >&2
    fi
}

# Set default values if environment variables are not provided
ICECAST_SOURCE_PASSWORD=${ICECAST_SOURCE_PASSWORD:-hackme}
ICECAST_ADMIN_PASSWORD=${ICECAST_ADMIN_PASSWORD:-hackme}
ICECAST_PASSWORD=${ICECAST_PASSWORD:-hackme}
ICECAST_HOSTNAME=${ICECAST_HOSTNAME:-icecast2}

# New mount-specific settings
ICECAST_STREAM_NAME=${ICECAST_STREAM_NAME:-"Default Stream"}
ICECAST_STREAM_DESCRIPTION=${ICECAST_STREAM_DESCRIPTION:-"Icecast2 Stream"}
ICECAST_MAX_LISTENERS=${ICECAST_MAX_LISTENERS:-20}

# Additional optional settings
ICECAST_MOUNT_NAME=${ICECAST_MOUNT_NAME:-/stream}
ICECAST_GENRE=${ICECAST_GENRE:-Various}
ICECAST_BITRATE=${ICECAST_BITRATE:-128}
ICECAST_PORT=${ICECAST_PORT:-8000}

# Apply global settings
set_global_value "$ICECAST_SOURCE_PASSWORD" "source-password"
set_global_value "$ICECAST_ADMIN_PASSWORD" "admin-password"
set_global_value "$ICECAST_HOSTNAME" "hostname"
set_global_value "$ICECAST_PORT" "port"

# Apply mount-specific settings
set_mount_value "$ICECAST_MOUNT_NAME" "mount-name"
set_mount_value "$ICECAST_PASSWORD" "password"
set_mount_value "$ICECAST_MAX_LISTENERS" "max-listeners"
set_mount_value "$ICECAST_STREAM_NAME" "stream-name"
set_mount_value "$ICECAST_STREAM_DESCRIPTION" "stream-description"
set_mount_value "$ICECAST_GENRE" "genre"
set_mount_value "$ICECAST_BITRATE" "bitrate"

# Escape special characters in stream name and description for XML
escape_xml() {
    echo "$1" | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g; s/"/\&quot;/g; s/'"'"'/\&apos;/g'
}

# Re-apply with escaped values for stream name and description
if [ -n "$ICECAST_STREAM_NAME" ]; then
    ESCAPED_STREAM_NAME=$(escape_xml "$ICECAST_STREAM_NAME")
    set_mount_value "$ESCAPED_STREAM_NAME" "stream-name"
fi

if [ -n "$ICECAST_STREAM_DESCRIPTION" ]; then
    ESCAPED_STREAM_DESCRIPTION=$(escape_xml "$ICECAST_STREAM_DESCRIPTION")
    set_mount_value "$ESCAPED_STREAM_DESCRIPTION" "stream-description"
fi

set -e

# Ensure proper ownership
chown -R icecast2 /var/log/icecast2
chown -R icecast2 /etc/icecast2

# Validate configuration before starting
echo "Validating Icecast2 configuration..."
if ! icecast2 -t -c /etc/icecast2/icecast.xml; then
    echo "Configuration validation failed!" >&2
    exit 1
fi

echo "Starting Icecast2..."
exec icecast2 -n -c /etc/icecast2/icecast.xml