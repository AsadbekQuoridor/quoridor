#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/godot.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include "engine.h"

using namespace godot;

class QBot : public RefCounted {
	GDCLASS(QBot, RefCounted);
	qb::Net net;
	bool ready = false;

protected:
	static void _bind_methods() {
		ClassDB::bind_method(D_METHOD("load_weights", "data"), &QBot::load_weights);
		ClassDB::bind_method(D_METHOD("think", "state", "h", "v", "ms"), &QBot::think);
	}

public:
	bool load_weights(const PackedByteArray &data) {
		ready = net.load(data.ptr(), data.size());
		return ready;
	}
	// state: pos0, pos1, walls0, walls1, turn, ply
	int think(const PackedInt32Array &s, const PackedByteArray &h, const PackedByteArray &v, int ms) {
		if (!ready || s.size() < 6 || h.size() < 64 || v.size() < 64) return -1;
		qb::Game g;
		g.pos[0] = s[0];
		g.pos[1] = s[1];
		g.walls[0] = s[2];
		g.walls[1] = s[3];
		g.turn = s[4];
		g.ply = s[5];
		for (int i = 0; i < 64; i++) {
			g.h[i] = h[i];
			g.v[i] = v[i];
		}
		return qb::best_move(g, net, ms);
	}
};

static void init_qbot(ModuleInitializationLevel level) {
	if (level == MODULE_INITIALIZATION_LEVEL_SCENE) ClassDB::register_class<QBot>();
}
static void end_qbot(ModuleInitializationLevel level) {}

extern "C" GDExtensionBool GDE_EXPORT qbot_init(GDExtensionInterfaceGetProcAddress address, const GDExtensionClassLibraryPtr library, GDExtensionInitialization *initialization) {
	GDExtensionBinding::InitObject obj(address, library, initialization);
	obj.register_initializer(init_qbot);
	obj.register_terminator(end_qbot);
	obj.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return obj.init();
}
