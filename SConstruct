env = SConscript("godot-cpp/SConstruct")
env.Append(CPPPATH=["."], CCFLAGS=["-O3", "-ffast-math"])
env.Default(env.SharedLibrary("bin/libqbot{}{}".format(env["suffix"], env["SHLIBSUFFIX"]), source=["qbot.cpp"]))
