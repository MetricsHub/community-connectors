# Shows the packages that the packageDetails tool found, and among their files, all, only the libraries, or none.

/^##NOPARAMETER##$/ { exit 2 }
/^##NOMANAGER##$/ { exit 3 }
/^##FILES##$/ { inFiles = 1; title = files == "all" ? "Files:" : "Libraries:"; next }
/^##END##$/ { inFiles = 0; print ""; next }

# The time when dpkg installed the package, that rpm gives itself
/^##INSTALLED## [0-9]+$/ { print "Installed: " strftime("%Y-%m-%dT%H:%M:%SZ", $2, 1); next }

!inFiles { print; next }

# All the files, or the shared libraries: libssl.so.3, ld-linux-x86-64.so.2, _socket.cpython-39-x86_64-linux-gnu.so,
# but not /etc/ld.so.conf, .libcrypto.so.1.1.1k.hmac nor ld.so.8.gz
files == "all" || files == "libraries" && !/^\/etc\// && /\.so(\.[0-9][0-9A-Za-z_]*)*$/ {
  if (title != "") print title
  title = ""
  print
}
