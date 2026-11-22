#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/math.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/vector2.hpp>
#include <godot_cpp/variant/vector3.hpp>

#include <algorithm>
#include <cmath>

using godot::Dictionary, godot::Vector2, godot::Vector3, godot::RefCounted;

template<typename T>
struct ObjectDataComponent
{
	T pos;
	T vel;
};

template<typename Position, typename Rotation, typename Scale>
struct ObjectData
{
	ObjectDataComponent<Position> position;
	ObjectDataComponent<Rotation> rotation;
	ObjectDataComponent<Scale> scale;
};

class LInterpolationSystem : public RefCounted
{
	GDCLASS(LInterpolationSystem, RefCounted)

public:
	LInterpolationSystem() = default;
	LInterpolationSystem(float frequency, float damping, float initial_response);
	~LInterpolationSystem() override = default;

	void set_parameters(float frequency, float damping, float initial_response);
	void update_system(float dt);

	// --- C++ Templated API (Matches original Raylib implementation) ---

	template<typename T>
	ObjectDataComponent<T> update_continues_data(float dt, const ObjectDataComponent<T>& data, const T& target_pos, const T& prev_target_pos)
	{
		T virtual_target = calculate_continues_virtual_target<T>(dt, target_pos, prev_target_pos);
		return update_data(dt, data, virtual_target, true);
	}

	template<typename T>
	ObjectDataComponent<T> update_non_continues_data(float dt, const ObjectDataComponent<T>& data, const T& target_pos, const T& prev_target_pos)
	{
		T virtual_target = calculate_non_continues_virtual_target<T>(dt, data, target_pos, prev_target_pos);
		return update_data(dt, data, virtual_target, false);
	}

	// --- GDScript-Exposed Wrappers (Return Dictionary: {"pos": T, "vel": T}) ---

	Dictionary update_continuous_float(float dt, float pos, float vel, float target_pos, float prev_target_pos);
	Dictionary update_continuous_vector2(float dt, Vector2 pos, Vector2 vel, Vector2 target_pos, Vector2 prev_target_pos);
	Dictionary update_continuous_vector3(float dt, Vector3 pos, Vector3 vel, Vector3 target_pos, Vector3 prev_target_pos);

	Dictionary update_non_continuous_float(float dt, float pos, float vel, float target_pos, float prev_target_pos);
	Dictionary update_non_continuous_vector2(float dt, Vector2 pos, Vector2 vel, Vector2 target_pos, Vector2 prev_target_pos);
	Dictionary update_non_continuous_vector3(float dt, Vector3 pos, Vector3 vel, Vector3 target_pos, Vector3 prev_target_pos);

protected:
	static void _bind_methods();

private:
	template<typename T>
	T calculate_continues_virtual_target(float dt, const T& target_pos, const T& prev_target_pos)
	{
		T target_vel = (target_pos - prev_target_pos) / dt;
		return target_pos + target_vel * m_k3;
	}

	template<typename T>
	T calculate_non_continues_virtual_target(float dt, const ObjectDataComponent<T>& data, const T& target_pos, const T& prev_target_pos)
	{
		T nearest_target_pos = remainder_value(target_pos - data.pos) + data.pos;
		T target_vel		 = remainder_value(target_pos - prev_target_pos) / dt;
		return nearest_target_pos + target_vel * m_k3;
	}

	template<typename T>
	ObjectDataComponent<T> update_data(float dt, const ObjectDataComponent<T>& data, const T& virtual_target, bool continues)
	{
		ObjectDataComponent<T> updated_data;

		updated_data.pos = data.pos + data.vel * dt;
		updated_data.vel = (data.vel * m_k2 + (virtual_target - updated_data.pos) * dt) / (m_k2 + m_k1 * dt);

		if ( !continues ) {
			updated_data.pos = modulo_value(updated_data.pos);
		}

		return updated_data;
	}

	float modulo_value(float value) const;
	Vector2 modulo_value(Vector2 value) const;
	Vector3 modulo_value(Vector3 value) const;

	float remainder_value(float value) const;
	Vector2 remainder_value(Vector2 value) const;
	Vector3 remainder_value(Vector3 value) const;

	float m_frequency		 = 1.0f;
	float m_damping			 = 1.0f;
	float m_initial_response = 0.0f;

	float m_w0 = 0.0f;
	float m_k1 = 0.0f;
	float m_k2 = 0.0f;
	float m_k3 = 0.0f;
};
