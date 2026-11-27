# Performance measurements

Windows 11, i7-13650HX, RTX 5050 Laptop, 16 GB RAM. Godot 4.4.1 Vulkan Mobile. At 1920×1080, High preset (index 2), the extracted game recorded 180 presented-frame callbacks during an active daytime street scene with moving pedestrians and traffic.

| Metric | Measurement |
| --- | ---: |
| Average FPS | 60.75 |
| Median frame interval | 16.68 ms |
| 95th percentile | 18.15 ms |
| 99th percentile | 19.09 ms |
| Longest interval | 19.58 ms |
| GPU memory reported by Godot | 169.3 MiB |

Earlier build of the same gameplay scene, 18 OS samples across an active session: process working set 414.1–421.0 MiB, CPU 0.5–2.9% of total logical capacity. NVIDIA system-wide readings were 12.0–14.0% GPU utilization and 992.0–992.0 MiB VRAM across all applications. Godot's release static-memory counter returned zero and is excluded. A subsequent ordinary no-argument launch of the final EXE reached a visible window in 0.47 s. That timing excludes time to player control.

High is a reasonable starting setting for the measured hardware. Medium reduces the shadow range and crowd density. The short sample covers a warm daytime spawn view. Long routes, heavy weather frame pacing, battery power and thermal throttling have not been benchmarked.
