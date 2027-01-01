env = SConscript("godot-cpp/SConstruct")
env.Append(CPPPATH=["."], CCFLAGS=["-O3", "-ffast-math"])
if env["platform"] == "android":
    # Godot APK'dagi eski libc++_shared.so ga bog'lanmaslik uchun C++ kutubxonasi ichiga qo'shiladi
    env.Append(LINKFLAGS=["-static-libstdc++"])
env.Default(env.SharedLibrary("bin/libqbot{}{}".format(env["suffix"], env["SHLIBSUFFIX"]), source=["qbot.cpp"]))
