#!/usr/bin/env bash

set -euo pipefail

usage() {
    printf 'Cách dùng: bash %s <ssh-target> <remote-project-dir>\n' "$0" >&2
    printf 'Ví dụ: bash %s deploy@server.example /home/deploy/metalift\n' "$0" >&2
    exit 2
}

if [[ $# -ne 2 ]]; then
    usage
fi

ssh_target=$1
remote_project_dir=$2

if [[ -z $ssh_target || $ssh_target == -* || $ssh_target == *[[:space:]]* ]]; then
    printf 'SSH target không hợp lệ. Dùng host hoặc user@host, không thêm tùy chọn SSH.\n' >&2
    exit 2
fi

if [[ $remote_project_dir != /* || $remote_project_dir =~ [[:cntrl:]] ]]; then
    printf 'Thư mục dự án trên server phải là đường dẫn tuyệt đối hợp lệ.\n' >&2
    exit 2
fi

if [[ ! -t 0 || ! -t 1 ]]; then
    printf 'Hãy chạy script trong terminal tương tác để nhập thông tin tài khoản.\n' >&2
    exit 2
fi

if ! command -v ssh >/dev/null 2>&1; then
    printf 'Không tìm thấy lệnh ssh trên máy này.\n' >&2
    exit 127
fi

IFS= read -r -p 'Username (để trống nếu không dùng): ' username
IFS= read -r -p 'Phone E.164 (để trống nếu không dùng): ' phone
IFS= read -r -p 'Tên hiển thị: ' display_name

if [[ $username =~ [[:cntrl:]] || $phone =~ [[:cntrl:]] || $display_name =~ [[:cntrl:]] ]]; then
    printf 'Thông tin tài khoản không được chứa ký tự điều khiển.\n' >&2
    exit 2
fi

if [[ -z $username && -z $phone ]]; then
    printf 'Cần nhập username hoặc phone.\n' >&2
    exit 2
fi

if [[ -z ${display_name//[[:space:]]/} ]]; then
    printf 'Tên hiển thị không được để trống.\n' >&2
    exit 2
fi

remote_command="cd -- $(printf '%q' "$remote_project_dir") && docker compose exec server python -m app.modules.auth.create_account"
account_args=(--role=ADMIN "--display-name=$display_name")

if [[ -n $username ]]; then
    account_args+=("--username=$username")
fi

if [[ -n $phone ]]; then
    account_args+=("--phone=$phone")
fi

for arg in "${account_args[@]}"; do
    printf -v quoted_arg '%q' "$arg"
    remote_command+=" $quoted_arg"
done

# SSH bắt buộc cấp TTY để CLI trong container có thể nhập mật khẩu ẩn.
printf -v remote_command 'bash -lc %q' "$remote_command"
exec ssh -tt "$ssh_target" "$remote_command"
