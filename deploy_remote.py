import sys
import pexpect

HOST = "46.34.163.66"
USER = "root"
PASSWORD = "ms2px"


def run_interactive(command: str, timeout: int = 900) -> int:
    child = pexpect.spawn(command, timeout=timeout, encoding="utf-8")
    try:
        while True:
            i = child.expect([
                r"Are you sure you want to continue connecting \(yes/no(?:/\[fingerprint\])?\)\?",
                r"[Pp]assword:",
                pexpect.EOF,
                pexpect.TIMEOUT,
            ])
            if i == 0:
                child.sendline("yes")
            elif i == 1:
                child.sendline(PASSWORD)
            elif i == 2:
                return child.exitstatus or 0
            else:
                try:
                    child.close(force=True)
                except Exception:
                    pass
                return 1
    finally:
        try:
            child.close()
        except Exception:
            pass


def scp_upload(local_path: str, remote_path: str) -> int:
    cmd = (
        f"scp -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "
        f"{local_path} {USER}@{HOST}:{remote_path}"
    )
    return run_interactive(cmd)


def ssh_run(remote_cmd: str) -> int:
    cmd = (
        f"ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "
        f"{USER}@{HOST} {remote_cmd}"
    )
    return run_interactive(cmd)


def main() -> int:
    code = scp_upload("/workspace/hr_dashboard_real_data.html", "/root/index.html")
    if code != 0:
        print("ERROR: uploading index.html failed", file=sys.stderr)
        return code

    code = scp_upload("/workspace/remote_deploy.sh", "/root/remote_deploy.sh")
    if code != 0:
        print("ERROR: uploading remote script failed", file=sys.stderr)
        return code

    code = ssh_run("/bin/sh /root/remote_deploy.sh")
    if code != 0:
        print("ERROR: remote deploy script failed", file=sys.stderr)
        return code

    return 0


if __name__ == "__main__":
    sys.exit(main())

