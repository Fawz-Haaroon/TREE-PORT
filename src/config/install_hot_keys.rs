use crate::exit_success;
use crate::library::file_ops::Rename;
use crate::library::results::{
    TreeportError,
    TreeportResult,
};
use crate::library::utility::make_tmp_path;
use std::fs::OpenOptions;
use std::io::{
    Read,
    Write,
};
use std::path::PathBuf;

const TREEPORT_SCRIPT_PATH: &str = ".treeport-key-bindings.zsh";
const ZSHRC_PATH: &str = ".zshrc";

pub fn install_hot_keys() -> TreeportResult<()> {
    // get our home directory
    let home_dir = if let Ok(home) = std::env::var("HOME") {
        if let Ok(path) = PathBuf::from(&home).canonicalize() {
            path
        } else {
            return TreeportError::new("$HOME, as set in your environment, does not appear to exist")
                .into();
        }
    } else {
        return TreeportError::new("$HOME does not appear to be set in your environment").into();
    };

    // check whether treeport-key-bindings.zsh is already sourced
    // and, if not, open ~/.zshrc append only for sourcing the treeport-key-bindings.zsh
    let mut buffer = String::new();
    let zshrc_path: PathBuf = home_dir.join(ZSHRC_PATH);
    let mut zshrc_file = OpenOptions::new()
        .read(true)
        .write(true)
        .append(true)
        .open(zshrc_path)
        .map_err(|err| {
            TreeportError::with_source(
                "Opening user's ~/.zshrc file failed for the following reason:",
                err,
            )
        })?;

    // read current zshrc to string buffer
    zshrc_file.read_to_string(&mut buffer)?;

    // check that there are not lines in the zshrc that contain "source" and "treeport-key-bindings.zsh"
    if !buffer
        .lines()
        .filter(|line| !line.starts_with('#'))
        .any(|line| line.contains("source") && line.contains("treeport-key-bindings.zsh"))
    {
        // append "source ~/.treeport-key-bindings.zsh" to zshrc
        zshrc_file.write_all(
            "\n# treeport: zsh hot keys script\nsource ~/.treeport-key-bindings.zsh\n".as_bytes(),
        )?;
    } else {
        return TreeportError::new(
            "treeport: zsh hot keys appear to already be sourced in the user's ~/.zshrc. Quitting. ",
        )
        .into();
    }

    // create key binding file -- done at compile time
    let zsh_hot_key_script = include_str!("../../scripts/treeport-key-bindings.zsh");

    // create paths to use
    let zsh_script_path: PathBuf = [&home_dir, &PathBuf::from(TREEPORT_SCRIPT_PATH)]
        .iter()
        .collect();
    let zsh_script_tmp_path = make_tmp_path(zsh_script_path.as_path());

    // create tmp file in user's home dir or will fail if file already exists
    match OpenOptions::new()
        .write(true)
        .create_new(true)
        .open(&zsh_script_tmp_path)
    {
        Ok(mut zsh_script_file) => {
            // write the byte string
            zsh_script_file.write_all(zsh_hot_key_script.as_bytes())?;

            // close the file
            drop(zsh_script_file);

            // then move tmp file to the final location
            match Rename::direct_quiet(
                &zsh_script_tmp_path,
                &zsh_script_path,
            ) {
                Ok(_) => {
                    eprintln!("treeport: zsh hot keys were installed successfully.");
                }
                Err(err) => {
                    return Err(TreeportError::with_source("treeport: could not move .treeport-key-bindings.zsh.tmp to .treeport-key-bindings.zsh for the following reason:", err.as_ref()).into())
                }
            }
        }
        Err(err) => {
            return Err(TreeportError::with_source(
                "Opening ~/.treeport-key-bindings.zsh.tmp file failed for the following reason: ",
                err,
            )
            .into());
        }
    }

    exit_success()
}
