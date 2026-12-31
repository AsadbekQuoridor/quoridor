#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/godot.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <atomic>
#include <thread>
#include "engine.h"

using namespace godot;

class QBot : public RefCounted {
	GDCLASS(QBot, RefCounted);
	qb::Net net;
	bool ready = false;
	std::atomic<bool> halt{false};
	std::unique_ptr<qb::Node> root; // qidiruv daraxti yurishlar orasida saqlanadi
	qb::Game at;

	static bool same(const qb::Game &a, const qb::Game &b) {
		return a.turn == b.turn && !std::memcmp(a.pos, b.pos, sizeof a.pos) && !std::memcmp(a.walls, b.walls, sizeof a.walls) && !std::memcmp(a.h, b.h, 64) && !std::memcmp(a.v, b.v, 64);
	}
	void move_to(const qb::Game &g) {
		if (root && same(at, g)) return;
		std::unique_ptr<qb::Node> next;
		if (root) {
			for (auto &e : root->e) {
				if (!e.c) continue;
				qb::Game c = at;
				qb::play(c, e.a);
				if (same(c, g)) {
					next = std::move(e.c);
					break;
				}
			}
		}
		root = next ? std::move(next) : std::make_unique<qb::Node>();
		at = g;
	}
	void grow() {
		std::vector<qb::Leaf> L;
		for (int b = 0; b < 8; b++) {
			qb::Leaf d;
			if (!qb::descend(*root, at, qb::pick(*root), d)) continue;
			bool dup = false;
			for (auto &x : L) dup |= x.path.back() == d.path.back();
			if (dup) continue;
			for (size_t i = 1; i < d.path.size(); i++) d.path[i]->n++;
			L.push_back(std::move(d));
		}
		int cores = std::max(1, std::min(4, (int)std::thread::hardware_concurrency()));
		std::atomic<size_t> next{0};
		auto work = [&] {
			for (size_t i; (i = next++) < L.size();) qb::expand(*L[i].path.back(), L[i].g, net);
		};
		std::vector<std::thread> pool;
		for (int i = 1; i < cores; i++) pool.emplace_back(work);
		work();
		for (auto &t : pool) t.join();
		for (auto &d : L) {
			for (size_t i = 1; i < d.path.size(); i++) d.path[i]->n--;
			qb::backup(d.path, d.path.back()->val);
		}
	}

protected:
	static void _bind_methods() {
		ClassDB::bind_method(D_METHOD("load_weights", "data"), &QBot::load_weights);
		ClassDB::bind_method(D_METHOD("think", "state", "h", "v", "ms"), &QBot::think);
		ClassDB::bind_method(D_METHOD("arm"), &QBot::arm);
		ClassDB::bind_method(D_METHOD("stop"), &QBot::stop);
	}

public:
	bool load_weights(const PackedByteArray &data) {
		ready = net.load(data.ptr(), data.size());
		return ready;
	}
	void arm() { halt = false; }
	void stop() { halt = true; }
	// ms > 0: shuncha vaqt o'ylab yurish qaytaradi; ms = 0: stop() gacha o'ylaydi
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
		if (qb::winner(g) != 2) return -1;
		move_to(g);
		if (root->e.empty()) qb::expand(*root, g, net);
		auto t0 = std::chrono::steady_clock::now();
		while (!halt && root->n < 40000) {
			if (ms > 0 && root->n > 0 && std::chrono::steady_clock::now() - t0 >= std::chrono::milliseconds(ms)) break;
			grow();
		}
		auto p = qb::improved(*root);
		auto score = [&](size_t i) { return (root->e[i].c ? root->e[i].c->n : 0) + p[i]; };
		size_t k = 0;
		for (size_t i = 0; i < root->e.size(); i++)
			if (score(i) > score(k)) k = i;
		return root->e.empty() ? -1 : root->e[k].a;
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
