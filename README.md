# CPU & GPU desktop widgets

Small, live-updating Windows desktop widgets inspired by the meters at the top of
[`htop`](https://htop.dev/) and [`nvtop`](https://github.com/Syllo/nvtop).

![GPU widget showing live utilization and memory history](docs/gpu-widget.png)

The widgets sit on the desktop layer, behind normal application windows:

- **CPU widget** — per-logical-core utilization bars, memory usage, total CPU load,
  process count, and uptime.
- **GPU widget** — NVIDIA GPU and memory utilization bars, clocks, temperature,
  power draw, and a rolling 60-second utilization graph.

Both update once per second. Drag a widget to move it, or right-click it to close it.
Positions are remembered between launches.

## Requirements

- Windows 10 or Windows 11
- [PowerShell 7](https://learn.microsoft.com/powershell/scripting/install/installing-powershell-on-windows)
- An NVIDIA driver that provides `nvidia-smi` for the GPU widget

The CPU widget works independently if no supported NVIDIA GPU is present.

## Install

Clone the repository and run the installer:

```powershell
git clone https://github.com/andrew-tawfeek/cpu-widget.git
cd cpu-widget
pwsh -ExecutionPolicy Bypass -File .\install.ps1
```

The installer starts both widgets, registers the `HardwareLoadWidgets` scheduled
task so they start at logon, and adds a global terminal command:

```powershell
usage-widget
```

Running the command while the widgets are already open is safe; each widget uses a
single-instance guard.

## Run without installing

Start both widgets directly:

```powershell
pwsh -ExecutionPolicy Bypass -File .\start-widgets.ps1
```

Or start either widget on its own:

```powershell
pwsh -ExecutionPolicy Bypass -File .\cpu-widget.ps1
pwsh -ExecutionPolicy Bypass -File .\gpu-widget.ps1
```

## Uninstall

```powershell
pwsh -File .\uninstall.ps1
```

This removes the startup task and global command. It does not alter NVIDIA drivers
or other system monitoring tools.

## Configuration

The widgets intentionally have no external configuration dependency. Appearance,
dimensions, and polling intervals can be adjusted in the PowerShell scripts.
Saved positions are stored in the user profile as:

- `~/.cpu-load-widget-pos.json`
- `~/.gpu-load-widget-pos.json`

## Privacy and security

All system metrics are collected locally through Windows performance counters,
CIM, and `nvidia-smi`. The widgets make no network requests and require no API keys
or account credentials.

## License

[MIT](LICENSE)
