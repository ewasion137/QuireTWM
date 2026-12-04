import os
import subprocess
import sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
PREVIEW_VIDEO = os.path.normpath(os.path.join(SCRIPT_DIR, "..", "Quire", "assets", "new-preview.mp4"))
LOGO_PATH = os.path.join(SCRIPT_DIR, "logo", "Quire.png")
OUT_PATH = os.path.join(SCRIPT_DIR, "QuireTWM_promo.mp4")

FONT_PATH = "C\\:/Windows/Fonts/seguisb.ttf"
if not os.path.exists("C:/Windows/Fonts/seguisb.ttf"):
    FONT_PATH = "C\\:/Windows/Fonts/arial.ttf"


def main():
    if not os.path.exists(PREVIEW_VIDEO):
        print(f"Error: Preview video not found at {PREVIEW_VIDEO}")
        sys.exit(1)

    has_logo = os.path.exists(LOGO_PATH)

    # 5 energetic 3.6s segments from the 47.8s preview (sped up 1.6x)
    segments = [
        (0.0, 5.8, "INFINITE HORIZONTAL RIBBON"),
        (8.0, 13.8, "MULTI-MONITOR WORKSPACES"),
        (17.0, 22.8, "SPRING PHYSICS & SMOOTH RESIZE"),
        (27.0, 32.8, "DYNAMIC ISLE & MINIMAP"),
        (37.0, 42.8, "OVERVIEW MODE & LAUNCHER"),
    ]

    seg_dur = 3.6
    intro_dur = 2.6
    outro_dur = 3.0
    fade_dur = 0.4

    inputs = ["-i", PREVIEW_VIDEO]
    if has_logo:
        inputs += ["-loop", "1", "-t", str(intro_dur), "-i", LOGO_PATH]
        inputs += ["-loop", "1", "-t", str(outro_dur), "-i", LOGO_PATH]

    filters = []

    # Intro (1280x720, 30fps)
    filters.append(
        f"color=c=0x090a10:s=1280x720:r=30:d={intro_dur}[intro_bg]"
    )
    if has_logo:
        filters.append("[1:v]scale=130:130:force_original_aspect_ratio=decrease[intro_logo]")
        filters.append("[intro_bg][intro_logo]overlay=(W-w)/2:(H-h)/2-70[intro_base]")
    else:
        filters.append("[intro_bg]null[intro_base]")

    filters.append(
        f"[intro_base]drawtext=fontfile='{FONT_PATH}':text='QuireTWM v1.0.0':"
        f"fontcolor=0xeef2f8:fontsize=52:x=(w-text_w)/2:y=(h/2)+30,"
        f"drawtext=fontfile='{FONT_PATH}':text='Scrollable Ribbon Tiling for Windows 10 & 11':"
        f"fontcolor=0x8aa8e8:fontsize=22:x=(w-text_w)/2:y=(h/2)+95,"
        f"fade=t=in:st=0:d=0.45[v_intro]"
    )

    # Feature segments
    seg_labels = []
    for idx, (start_t, end_t, label) in enumerate(segments):
        lbl = f"v_seg{idx}"
        seg_labels.append(lbl)
        safe_label = label.replace(":", "\\:")
        filters.append(
            f"[0:v]trim=start={start_t}:end={end_t},setpts=(PTS-STARTPTS)/1.6,"
            f"fps=30,scale=1280:720:force_original_aspect_ratio=decrease,"
            f"pad=1280:720:(ow-iw)/2:(oh-ih)/2:color=0x090a10,"
            f"trim=duration={seg_dur},setpts=PTS-STARTPTS,"
            f"drawbox=x=28:y=638:w=470:h=48:color=0x090a10@0.82:t=fill,"
            f"drawbox=x=28:y=638:w=4:h=48:color=0x8aa8e8@0.95:t=fill,"
            f"drawtext=fontfile='{FONT_PATH}':text='{safe_label}':"
            f"fontcolor=0xf0f4fa:fontsize=21:x=48:y=652[{lbl}]"
        )

    # Outro
    filters.append(
        f"color=c=0x090a10:s=1280x720:r=30:d={outro_dur}[outro_bg]"
    )
    if has_logo:
        filters.append("[2:v]scale=110:110:force_original_aspect_ratio=decrease[outro_logo]")
        filters.append("[outro_bg][outro_logo]overlay=(W-w)/2:(H-h)/2-75[outro_base]")
    else:
        filters.append("[outro_bg]null[outro_base]")

    filters.append(
        f"[outro_base]drawtext=fontfile='{FONT_PATH}':text='QuireTWM v1.0.0':"
        f"fontcolor=0xeef2f8:fontsize=46:x=(w-text_w)/2:y=(h/2)+20,"
        f"drawtext=fontfile='{FONT_PATH}':text='ewasion137.github.io/Quire':"
        f"fontcolor=0x8aa8e8:fontsize=24:x=(w-text_w)/2:y=(h/2)+80,"
        f"fade=t=out:st={outro_dur - 0.6}:d=0.6[v_outro]"
    )

    # Chain xfade transitions across intro + segments + outro
    all_clips = [("v_intro", intro_dur)] + [(l, seg_dur) for l in seg_labels] + [("v_outro", outro_dur)]
    cur_label = all_clips[0][0]
    cur_time = all_clips[0][1]

    for i in range(1, len(all_clips)):
        next_label, next_dur = all_clips[i]
        out_label = f"xf{i}" if i < len(all_clips) - 1 else "v_final"
        offset = max(0.1, cur_time - fade_dur)
        filters.append(
            f"[{cur_label}][{next_label}]xfade=transition=fade:duration={fade_dur}:offset={offset:.3f}[{out_label}]"
        )
        cur_label = out_label
        cur_time = offset + next_dur

    filter_complex = ";".join(filters)

    cmd = [
        "ffmpeg",
        "-y",
        *inputs,
        "-filter_complex", filter_complex,
        "-map", "[v_final]",
        "-c:v", "libx264",
        "-preset", "fast",
        "-crf", "18",
        "-pix_fmt", "yuv420p",
        "-movflags", "+faststart",
        OUT_PATH,
    ]

    print("Running ffmpeg (fast preset)...")
    res = subprocess.run(cmd)
    if res.returncode != 0:
        print("ffmpeg failed!")
        sys.exit(res.returncode)

    print(f"Done! Saved promo video to: {OUT_PATH}")


if __name__ == "__main__":
    main()
