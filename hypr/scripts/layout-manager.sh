#!/bin/bash

state_file="$HOME/.config/hypr/workspace_layouts.json"

# Khởi tạo file nếu chưa có
if [ ! -f "$state_file" ]; then
    echo '{}' > "$state_file"
fi

# Lấy workspace hiện tại
current_workspace=$(hyprctl activeworkspace -j | jq -r '.id')

# Lấy layout thực tế đang chạy trong Hyprland
actual_layout=$(hyprctl getoption general:layout -j | jq -r '.str')

# Lấy layout đã lưu của workspace
saved_layout=$(jq -r ".\"$current_workspace\" // \"dwindle\"" "$state_file")

# Hàm toggle layout
toggle_layout() {
    # Toggle dựa trên layout thực tế hiện tại
    if [ "$actual_layout" = "dwindle" ]; then
        new_layout="master"
    else
        new_layout="dwindle"
    fi

    # Áp dụng layout mới
    hyprctl keyword general:layout "$new_layout"

    # Lưu trạng thái vào JSON
    jq ".\"$current_workspace\" = \"$new_layout\"" "$state_file" > "$state_file.tmp"
    mv "$state_file.tmp" "$state_file"
}

# Hàm restore layout khi chuyển workspace
restore_layout() {
    # Chỉ restore nếu layout thực tế khác với layout đã lưu
    if [ "$actual_layout" != "$saved_layout" ]; then
        hyprctl keyword general:layout "$saved_layout"
    fi
}

# Hàm set layout cho workspace cụ thể
set_layout() {
    workspace=$1
    layout=$2

    # Kiểm tra tham số
    if [ -z "$workspace" ] || [ -z "$layout" ]; then
        echo "Usage: $0 set <workspace_id> <dwindle|master>"
        exit 1
    fi

    # Kiểm tra layout hợp lệ
    if [ "$layout" != "dwindle" ] && [ "$layout" != "master" ]; then
        echo "Error: Layout must be 'dwindle' or 'master'"
        exit 1
    fi

    # Lưu vào JSON
    jq ".\"$workspace\" = \"$layout\"" "$state_file" > "$state_file.tmp"
    mv "$state_file.tmp" "$state_file"

    # Nếu đang ở workspace đó thì apply luôn
    if [ "$workspace" = "$current_workspace" ]; then
        hyprctl keyword general:layout "$layout"
        echo "Applied $layout to current workspace $workspace"
    else
        echo "Saved $layout for workspace $workspace (will apply when switching to it)"
    fi
}

# Hàm hiển thị status cho waybar
show_status() {
    # Hiển thị layout thực tế đang chạy
    if [ "$actual_layout" = "master" ]; then
        echo ' '
    else
        echo ' '
    fi
}

# Hàm hiển thị danh sách layout đã lưu
list_layouts() {
    echo "=== Saved Layouts ==="
    jq -r 'to_entries | .[] | "Workspace \(.key): \(.value)"' "$state_file"
    echo ""
    echo "Current workspace: $current_workspace"
    echo "Current layout: $actual_layout"
}

# Hàm reset tất cả về mặc định
reset_layouts() {
    echo '{}' > "$state_file"
    hyprctl keyword general:layout "dwindle"
    echo "Reset all workspaces to default (dwindle)"
}

# Main - xử lý tham số đầu vào
case "$1" in
    toggle)
        toggle_layout
        ;;
    restore)
        restore_layout
        ;;
    status)
        show_status
        ;;
    set)
        set_layout "$2" "$3"
        ;;
    list)
        list_layouts
        ;;
    reset)
        reset_layouts
        ;;
    *)
        echo "Usage: $0 {toggle|restore|status|set|list|reset}"
        echo ""
        echo "Commands:"
        echo "  toggle              - Toggle layout in current workspace"
        echo "  restore             - Restore saved layout for current workspace"
        echo "  status              - Show current layout (JSON for waybar)"
        echo "  set <ws> <layout>   - Set layout for specific workspace"
        echo "  list                - List all saved layouts"
        echo "  reset               - Reset all workspaces to dwindle"
        echo ""
        echo "Examples:"
        echo "  $0 set 1 dwindle"
        echo "  $0 set 2 master"
        echo "  $0 list"
        exit 1
        ;;
esac
