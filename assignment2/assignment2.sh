#!/bin/bash

# ==============================================================================
# Mandatory Assignment 2 - Bash Scripting
# University of Oslo - IN3110/IN4110
#
# This script contains solutions for:
#   2.1: Moving Files to a Destination (move function)
#   2.2: A Simple Time Tracker (track function)
#   2.3: Making The Time Tracker Useful (log command)
#
# To use these functions, source this file: `source assignment2.sh`
# ==============================================================================

# ------------------------------------------------------------------------------
# 2.1: Moving Files to a Destination
#
# Implements the `move` function with support for all optional requirements.
#
# Usage:
#   move <src> <dst> [file_pattern] [--create-dir] [--timestamped-dir]
#
# Examples:
#   move /path/to/source /path/to/destination
#   move /path/to/source /path/to/destination "*.txt"
#   move /path/to/source /path/to/destination --create-dir
#   move /path/to/source /path/to/destination --timestamped-dir
# ------------------------------------------------------------------------------

move() {
    # Check for at least two command line arguments (src and dst)
    if [ "$#" -lt 2 ]; then
        echo "Error: Two or more arguments are required."
        echo "Usage: move <src> <dst> [file_pattern] [--create-dir] [--timestamped-dir]"
        return 1
    fi

    local src="$1"
    local dst="$2"
    local file_pattern="*"
    local create_dir=false
    local timestamped_dir=false

    # Parse optional arguments
    for arg in "$@"; do
        case "$arg" in
            --create-dir)
                create_dir=true
                ;;
            --timestamped-dir)
                timestamped_dir=true
                ;;
            -*)
                ;;
            *)
                # Check if the argument is a file pattern
                if [[ "$arg" == *"*"* || "$arg" == *"?"* ]]; then
                    file_pattern="$arg"
                fi
                ;;
        esac
    done

    # Check if the source directory exists
    if [ ! -d "$src" ]; then
        echo "Error: Source directory '$src' does not exist."
        return 1
    fi

    # Handle destination directory creation based on flags
    if [ "$timestamped_dir" = true ]; then
        local timestamp=$(date +%Y-%m-%d-%H-%M)
        dst="$dst/$timestamp"
        echo "Creating timestamped directory '$dst'..."
        mkdir -p "$dst"
    elif [ "$create_dir" = true ]; then
        if [ ! -d "$dst" ]; then
            echo "Destination directory '$dst' does not exist. Creating it now."
            mkdir -p "$dst"
        fi
    fi

    # Check that the destination directory exists after checks/creation
    if [ ! -d "$dst" ]; then
        echo "Error: Destination directory '$dst' does not exist."
        return 1
    fi

    # Loop through and move files based on the pattern
    echo "Moving files from '$src' to '$dst'..."
    local files_moved=0
    for file in "$src"/$file_pattern; do
        if [ -e "$file" ]; then
            mv "$file" "$dst/"
            ((files_moved++))
        fi
    done

    echo "Finished. Moved $files_moved file(s)."
}

# ------------------------------------------------------------------------------
# 2.2 & 2.3: A Simple Time Tracker
#
# Implements the `track` function with support for all required commands.
#
# Usage:
#   track start <label>
#   track stop
#   track status
#   track log
# ------------------------------------------------------------------------------

# Define the log file path. The user can export a different path in their .bashrc.
export LOGFILE="${LOGFILE:-$HOME/.local/share/track_log.txt}"

track() {
    # Check if the ~/.local/share directory exists, create it if not
    mkdir -p "$HOME/.local/share"
    
    # Check if the log file exists, create it if not
    if [ ! -f "$LOGFILE" ]; then
        touch "$LOGFILE"
    fi

    local command="$1"
    local label="$2"

    case "$command" in
        start)
            # Check if a task is already running
            local active_tasks=$(grep -c "^START" "$LOGFILE")
            local stopped_tasks=$(grep -c "^END" "$LOGFILE")
            
            if [ "$active_tasks" -gt "$stopped_tasks" ]; then
                echo "Error: A task is already running. Run 'track status' to see the details."
                return 1
            fi
            
            # Check for a label
            if [ -z "$label" ]; then
                echo "Error: A label is required to start a new task."
                echo "Usage: track start <label>"
                return 1
            fi

            # Log the start time and label
            echo "START $(date)" >> "$LOGFILE"
            echo "LABEL $label" >> "$LOGFILE"
            echo "Task '$label' started at $(date)."
            ;;

        stop)
            # Check if a task is running
            local active_tasks=$(grep -c "^START" "$LOGFILE")
            local stopped_tasks=$(grep -c "^END" "$LOGFILE")
            
            if [ "$active_tasks" -le "$stopped_tasks" ]; then
                echo "Error: No task is currently running."
                return 1
            fi
            
            # Log the stop time
            echo "END $(date)" >> "$LOGFILE"
            echo "Task stopped."
            ;;

        status)
            # Check if a task is running
            local active_tasks=$(grep -c "^START" "$LOGFILE")
            local stopped_tasks=$(grep -c "^END" "$LOGFILE")

            if [ "$active_tasks" -gt "$stopped_tasks" ]; then
                local current_label=$(grep "LABEL" "$LOGFILE" | tail -1 | cut -d' ' -f2-)
                local start_time=$(grep "START" "$LOGFILE" | tail -1 | cut -d' ' -f2- | xargs -I {} date -d {} +%s)
                local current_time=$(date +%s)
                local elapsed_seconds=$((current_time - start_time))
                local duration=$(printf '%02d:%02d:%02d' $((elapsed_seconds/3600)) $(( (elapsed_seconds%3600)/60 )) $((elapsed_seconds%60)) )
                echo "Currently tracking '$current_label' for $duration."
            else
                echo "No active task. Run 'track start <label>' to begin."
            fi
            ;;

        log)
            echo "Time spent on tasks:"
            
            local line_count=0
            local start_time=""
            local end_time=""
            local label=""

            while read -r line; do
                if [[ "$line" =~ ^START ]]; then
                    start_time=$(echo "$line" | cut -d' ' -f2-)
                elif [[ "$line" =~ ^LABEL ]]; then
                    label=$(echo "$line" | cut -d' ' -f2-)
                elif [[ "$line" =~ ^END ]]; then
                    end_time=$(echo "$line" | cut -d' ' -f2-)
                    
                    # Calculate duration in seconds
                    start_sec=$(date -d "$start_time" +%s)
                    end_sec=$(date -d "$end_time" +%s)
                    duration_sec=$((end_sec - start_sec))

                    # Format the duration as HH:MM:SS
                    formatted_duration=$(printf '%02d:%02d:%02d' $((duration_sec/3600)) $(( (duration_sec%3600)/60 )) $((duration_sec%60)) )
                    echo "Task: $label | Duration: $formatted_duration"
                fi
            done < "$LOGFILE"
            ;;

        *)
            # Display helpful message for unknown commands
            echo "Invalid command. Supported commands are:"
            echo "  track start <label> - Starts a new task with a label."
            echo "  track stop          - Stops the current task."
            echo "  track status        - Shows the current active task."
            echo "  track log           - Displays the total time spent on each task."
            return 1
            ;;
    esac
}
