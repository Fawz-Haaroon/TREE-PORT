#!/usr/bin/env bash

## Note: env is zsh/bash here but could maybe/should work in zsh/bash too? ##

set -euf -o pipefail
#set -x

function print_err_exit {
        print_err "$*"
        exit 1
}

function print_err {
        printf "%s\n" "ERROR: $*" 1>&2
}

function print_info {
        printf "%b\n" "$*"
}

function prep_exec {
        [[ -n "$(
                command -v mkdir
                exit 0
        )" ]] || print_err_exit "'mkdir' is required to execute 'install-from-source.bash'.  Please check that 'mkdir' is in your path."
        [[ -n "$(
                command -v install
                exit 0
        )" ]] || print_err_exit "'install' is required to execute 'install-from-source.bash'.  Please check that 'install' is in your path."
        [[ -n "$(
                command -v bash
                exit 0
        )" ]] || print_err_exit "'bash' is required to execute 'install-from-source.bash'.  Please check that 'bash' is in your path."
        [[ -n "$(
                command -v cargo
                exit 0
        )" ]] || print_err_exit "'cargo' is required to execute 'install-from-source.bash'.  Please check that 'cargo' is in your path."
        [[ -n "$(
                command -v git
                exit 0
        )" ]] || print_err_exit "'git' is required to execute 'install-from-source.bash'.  Please check that 'git' is in your path."
}

function prep_sudo {
        local sudo_program=""

        local -a program_list=(
                sudo
                doas
                pkexec
        )

        for p in "${program_list[@]}"; do
                sudo_program="$(
                        command -v "$p"
                        exit 0
                )"
                [[ -z "$sudo_program" ]] || break
        done

        [[ -n "$sudo_program" ]] ||
                print_err_exit "'sudo'-like program is required to execute.  Please check that 'sudo' (or 'doas' or 'pkexec') is in your path."

        printf "%s" "$sudo_program"
}

function build_treeport() {
        print_info "Building treeport..."

        [[ ! -d "./treeport" ]] || rm -rf "./treeport"
        git clone https://github.com/treeport.git

        cd treeport
        cargo build --release --locked --features "std"
        cd - 2>&1 > /dev/null
}

function install_treeport() {
        local sudo_program=""
        sudo_program="$1"
        [[ -n "$sudo_program" ]] || print_err_exit "sudo-like program is required to execute."

        [[ -d "./treeport" ]] || print_err_exit "Working build path does not exist."

        print_info "Installing treeport..."

        cd treeport

        $sudo_program mkdir -p /usr/local/bin && $sudo_program mkdir -p /usr/local/share/doc/treeport && $sudo_program mkdir -p /usr/local/share/licenses/treeport

        # install executable
        $sudo_program install -vDm755 "target/release/treeport" "/usr/local/bin/treeport"

        # install bowie script
        $sudo_program install -vDm755 "scripts/bowie.bash" "/usr/local/bin/bowie"

        # install ounce script
        $sudo_program install -vDm755 "scripts/ounce.bash" "/usr/local/bin/ounce"

        # install nicotine script
        $sudo_program install -vDm755 "scripts/nicotine.bash" "/usr/local/bin/nicotine"

        # install equine script
        $sudo_program install -vDm755 "scripts/equine.bash" "/usr/local/bin/equine"

        # install man page
        $sudo_program install -vDm644 "treeport.1" "/usr/local/share/man/man1/treeport.1"

        # install README.md
        $sudo_program install -vDm644 "README.md" "/usr/local/share/doc/treeport/README.md"

        # install LICENSE
        $sudo_program install -vDm644 "LICENSE" "/usr/local/share/licenses/treeport/LICENSE"

        cd - 2>&1 > /dev/null
}

function run_install() {
        prep_exec
        local sudo_program="$( prep_sudo )"
        [[ -n "$sudo_program" ]] || print_err_exit "sudo-like program is required to execute."

    trap "[[ ! -d "./treeport" ]] || rm -rf "./treeport"" EXIT

        build_treeport
        install_treeport $sudo_program

}

run_install