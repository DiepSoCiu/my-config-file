#!/usr/bin/env bash

# Lấy đường dẫn thư mục chứa script
SCRIPT_DIR="$(dirname "$(readlink -f "$0")")"

# Biến toàn cục
CURRENT_DAY=$(date +"%d")
CURRENT_MONTH=$(date +"%m")
CURRENT_YEAR=$(date +"%Y")
display_month=$(date +"%-m")
display_year=$(date +"%Y")

# Các tùy chọn điều hướng
PREV_YEAR="⏪ Previous Year"
PREV_MONTH="◀ Previous Month"
TODAY="🏠 Today"
NEXT_MONTH="Next Month ▶"
NEXT_YEAR="Next Year ⏩"

last_selected=""

# Format calendar với bold cho ngày hiện tại
format_calendar_with_bold() {
    local cal_output="$1"
    local day_to_bold="$2"
    local is_current_month="$3"

    # Lấy calendar body (bỏ header)
    local cal_body=$(echo "$cal_output" | tail -n +3)
    local cal_header=$(echo "$cal_output" | head -n 2)

    # Nếu là tháng hiện tại, bold ngày hôm nay
    if [[ "$is_current_month" == "true" ]]; then
        # Tìm và thay thế ngày hiện tại với format bold
        # Sử dụng sed để wrap ngày với markup pango
        cal_body=$(echo "$cal_body" | sed -E "s/(^| )($day_to_bold)( |$)/\1<b><u>\2<\/u><\/b>\3/g")
    fi

    echo "$cal_header"
    echo "$cal_body"
}

# In calendar của tháng
print_calendar() {
    local month=$1
    local year=$2

    # Tạo calendar
    local cal_output=$(cal -m "$month" "$year" 2>/dev/null || cal "$month" "$year")

    # Kiểm tra có phải tháng hiện tại không
    local is_current="false"
    if [[ "$(printf "%02d" $month)" == "$CURRENT_MONTH" ]] && [[ "$year" == "$CURRENT_YEAR" ]]; then
        is_current="true"
    fi

    # Format và bold ngày hiện tại nếu cần
    format_calendar_with_bold "$cal_output" "$CURRENT_DAY" "$is_current"
}

# Tạo menu với các nút điều hướng
create_menu() {
    local calendar=$(print_calendar "$display_month" "$display_year")

    # Tạo menu với spacing đẹp
    cat << EOF
$PREV_YEAR
$PREV_MONTH
$TODAY

$calendar

$NEXT_MONTH
$NEXT_YEAR
EOF
}

# Tính toán row được chọn
calculate_selected_row() {
    local total_lines=$(create_menu | wc -l)
    local calendar_start=5  # Dòng bắt đầu của calendar

    # Mặc định chọn TODAY button
    local selected=2

    # Nếu là tháng hiện tại, tìm dòng của ngày hiện tại
    if [[ "$(printf "%02d" $display_month)" == "$CURRENT_MONTH" ]] && [[ "$display_year" == "$CURRENT_YEAR" ]]; then
        local calendar=$(print_calendar "$display_month" "$display_year")
        local day_line=$(echo "$calendar" | grep -n "\<$CURRENT_DAY\>" | head -1 | cut -d: -f1)
        if [[ -n "$day_line" ]]; then
            selected=$((calendar_start + day_line - 1))
        fi
    fi

    # Nếu vừa click một nút, giữ vị trí đó
    case "$last_selected" in
        "$PREV_YEAR")   selected=0 ;;
        "$PREV_MONTH")  selected=1 ;;
        "$TODAY")       selected=2 ;;
        "$NEXT_MONTH")  selected=$((total_lines - 2)) ;;
        "$NEXT_YEAR")   selected=$((total_lines - 1)) ;;
    esac

    echo "$selected"
}

# Hiển thị calendar với rofi
show_calendar() {
    local header_date=$(date -d "$display_year-$display_month-01" "+%B %Y" 2>/dev/null)
    local today_info=$(date '+%A, %d %B %Y')
    local menu=$(create_menu)
    local selected_row=$(calculate_selected_row)

    # Urgent rows cho các nút điều hướng
    local total_lines=$(echo "$menu" | wc -l)
    local urgent="0,1,2,$((total_lines - 2)),$((total_lines - 1))"

    echo "$menu" | rofi -dmenu \
        -markup-rows \
        -theme "$SCRIPT_DIR/calendar.rasi" \
        -p "📅 $header_date" \
        -mesg "Today: $today_info" \
        -selected-row "$selected_row" \
        -u "$urgent" \
        -no-custom
}

# Xử lý điều hướng
handle_selection() {
    local selection="$1"

    case "$selection" in
        "$PREV_YEAR")
            ((display_year--))
            return 0
            ;;
        "$PREV_MONTH")
            ((display_month--))
            if [[ $display_month -lt 1 ]]; then
                display_month=12
                ((display_year--))
            fi
            return 0
            ;;
        "$TODAY")
            display_month=$(date +"%-m")
            display_year=$(date +"%Y")
            return 0
            ;;
        "$NEXT_MONTH")
            ((display_month++))
            if [[ $display_month -gt 12 ]]; then
                display_month=1
                ((display_year++))
            fi
            return 0
            ;;
        "$NEXT_YEAR")
            ((display_year++))
            return 0
            ;;
        *)
            return 1
            ;;
    esac
}

# Main loop
main() {
    while true; do
        selected=$(show_calendar)
        exit_code=$?

        # Nếu ESC hoặc không chọn gì, thoát
        if [[ $exit_code -ne 0 ]] || [[ -z "$selected" ]]; then
            break
        fi

        last_selected="$selected"

        # Xử lý lựa chọn
        if ! handle_selection "$selected"; then
            # Nếu không phải nút điều hướng, thoát (click vào ngày)
            break
        fi
    done
}

# Chạy chương trình
main
