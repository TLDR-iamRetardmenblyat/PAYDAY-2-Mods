"""Sora personal picture maker. Python 3.9+, Tk and Pillow."""
from pathlib import Path
import sys, subprocess, os, struct, tempfile, shutil
import tkinter as tk
from tkinter import filedialog, messagebox, ttk

REL = Path("Assets/NepgearsyHUDReborn/HUD/Personal.texture")
HOME = Path(__file__).resolve().parent

def picture(im, zoom, x, y, shade):
    from PIL import Image
    w, h = 538, 180
    scale = max(w/im.width, h/im.height) * zoom/100
    a, b = w/scale, h/scale
    left, top = (im.width-a)*x/100, (im.height-b)*y/100
    out = im.resize((w,h), Image.Resampling.LANCZOS,
        box=(max(0,left),max(0,top),min(im.width,left+a),min(im.height,top+b)))
    if shade:
        alpha = out.getchannel("A")
        out = Image.blend(out, Image.new("RGBA", out.size, "black"), shade/100)
        out.putalpha(alpha)
    return out

def dds(im):
    header = [124,0x81007,im.height,im.width,im.width*4,0,0]+[0]*11
    header += [32,65,0,32,0xff0000,0xff00,0xff,0xff000000,0x1000,0,0,0,0]
    return b"DDS "+struct.pack("<31I",*header)+im.tobytes("raw","BGRA")

def write(path, data):
    with tempfile.NamedTemporaryFile(dir=path.parent,delete=False) as f:
        temp = Path(f.name)
        f.write(data)
    try:
        if path.exists():
            shutil.copyfile(path, path.with_suffix(".texture.bak"))
        os.replace(temp,path)
    finally:
        temp.unlink(missing_ok=True)

def main():
    root = tk.Tk()
    root.title("Sora  /  Personal HUD")
    root.withdraw()
    try:
        from PIL import Image, ImageTk, ImageOps
        Image.Resampling
    except (ImportError,AttributeError):
        if not messagebox.askyesno("Picture support","Install Pillow for this app in a private Python folder? This needs an internet connection."):
            return
        try:
            target = Path.home()/".sora-picture"/sys.implementation.cache_tag
            subprocess.run([sys.executable,"-m","pip","install","--only-binary=:all:","--target",str(target),"--upgrade","Pillow>=10"],check=True)
            os.execl(sys.executable,sys.executable,str(Path(__file__).resolve()))
        except Exception as e:
            messagebox.showerror("Setup failed",f"{e}\\nUse a Python installation with pip, Tk and Pillow.")
        return
    root.deiconify()
    body = ttk.Frame(root,padding=18)
    body.pack(fill="both",expand=True)
    ttk.Label(body,text="Your HUD picture",font=("TkDefaultFont",17,"bold")).pack(anchor="w")
    ttk.Label(body,text="Choose a picture, adjust the crop, then save with PAYDAY 2 closed.").pack(anchor="w",pady=6)
    canvas=tk.Canvas(body,width=538,height=180,bg="#192333",highlightthickness=0)
    canvas.pack(pady=8)
    canvas.create_text(269,90,text="PNG   /   JPG   /   WEBP",fill="white")
    source = None
    values=[]
    def render(*args):
        if source is None: return
        canvas.result=picture(source,*(v.get() for v in values))
        canvas.photo=ImageTk.PhotoImage(canvas.result)
        canvas.delete("all")
        canvas.create_image(0,0,anchor="nw",image=canvas.photo)
    def choose():
        nonlocal source
        path=filedialog.askopenfilename(title="Choose your picture",filetypes=[("Pictures","*.png *.jpg *.jpeg *.webp *.bmp *.gif"),("All files","*")])
        if not path: return
        try:
            with Image.open(path) as im:
                im.thumbnail((3000,3000))
                source=ImageOps.exif_transpose(im).convert("RGBA")
            render()
            save_button.configure(state="normal")
        except Exception as e: messagebox.showerror("Cannot open picture",str(e))
    def save():
        dest=HOME/REL
        if not dest.is_file():
            folder=filedialog.askdirectory(title="Choose the installed Sora's HUD Reborn folder")
            if not folder: return
            dest=Path(folder)/REL
            if not dest.is_file():
                messagebox.showerror("Folder not recognized","Choose the updated Sora's HUD Reborn folder containing main.xml and Assets.")
                return
        if not messagebox.askyesno("Save personal picture",f"Replace {dest}?\\n\\nThe current picture will be copied to Personal.texture.bak."): return
        try: write(dest,dds(canvas.result))
        except OSError as e:
            messagebox.showerror("Save failed",str(e))
            return
        messagebox.showinfo("Picture saved","Restart PAYDAY 2. In Sora HUD Control Panel → HUD Options, enable Use my custom HUD picture.")
    for title,low,high,start in [("Zoom",100,350,100),("Horizontal",0,100,50),("Vertical",0,100,50),("Darken",0,80,20)]:
        row=ttk.Frame(body)
        row.pack(fill="x")
        ttk.Label(row,text=title,width=13).pack(side="left")
        var=tk.IntVar(value=start)
        values.append(var)
        tk.Scale(row,from_=low,to=high,variable=var,orient="horizontal",command=render,highlightthickness=0).pack(side="left",expand=True,fill="x")
    buttons=ttk.Frame(body)
    buttons.pack(fill="x",pady=10)
    ttk.Button(buttons,text="Choose picture…",command=choose).pack(side="left")
    save_button=ttk.Button(buttons,text="Save to HUD",command=save,state="disabled")
    save_button.pack(side="right")
    root.mainloop()

if __name__=="__main__":
    deps=Path.home()/".sora-picture"/sys.implementation.cache_tag
    if deps.is_dir(): sys.path.insert(0,str(deps))
    main()
