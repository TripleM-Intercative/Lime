#include "interpolation_system.h"
#include <godot_cpp/core/class_db.hpp>

LInterpolationSystem::LInterpolationSystem(float frequency, float damping, float initial_response)
{
	set_parameters(frequency, damping, initial_response);
}

void LInterpolationSystem::set_parameters(float frequency, float damping, float initial_response)
{
	m_frequency		   = frequency;
	m_damping		   = damping;
	m_initial_response = initial_response;
}

void LInterpolationSystem::update_system(float dt)
{
	if ( dt < 0.0001f ) {
		return;
	}

	m_w0 = 2.0f * static_cast<float>(Math_PI) * std::max(m_frequency, 0.0001f);

	m_k1 = 2.0f * m_damping / m_w0;
	m_k2 = 1.0f / (m_w0 * m_w0);
	m_k3 = (m_initial_response * m_damping) / m_w0;

	if ( dt * m_w0 > m_damping ) {
		float damped_w0	   = m_w0 * std::sqrt(std::abs(m_damping * m_damping - 1.0f));
		float exp_decay	   = std::exp(-m_damping * m_w0 * dt);
		float pole_product = exp_decay * exp_decay;
		float pole_sum;

		if ( m_damping < 1.0f ) {
			pole_sum = exp_decay * (2.0f * std::cos(damped_w0 * dt));
		} else {
			pole_sum = exp_decay * (2.0f * std::cosh(damped_w0 * dt));
		}

		float discrete_factor = dt / (1.0f + pole_product - pole_sum);
		m_k1				  = (1.0f - pole_product) * discrete_factor;
		m_k2				  = dt * discrete_factor;
	}
}

// --- GDScript Wrappers ---

Dictionary LInterpolationSystem::update_continuous_float(float dt, float pos, float vel, float target_pos, float prev_target_pos)
{
	auto res = update_continues_data<float>(dt, {pos, vel}, target_pos, prev_target_pos);
	Dictionary out;
	out["pos"] = res.pos;
	out["vel"] = res.vel;
	return out;
}

Dictionary LInterpolationSystem::update_continuous_vector2(float dt, Vector2 pos, Vector2 vel, Vector2 target_pos, Vector2 prev_target_pos)
{
	auto res = update_continues_data<Vector2>(dt, {pos, vel}, target_pos, prev_target_pos);
	Dictionary out;
	out["pos"] = res.pos;
	out["vel"] = res.vel;
	return out;
}

Dictionary LInterpolationSystem::update_continuous_vector3(float dt, Vector3 pos, Vector3 vel, Vector3 target_pos, Vector3 prev_target_pos)
{
	auto res = update_continues_data<Vector3>(dt, {pos, vel}, target_pos, prev_target_pos);
	Dictionary out;
	out["pos"] = res.pos;
	out["vel"] = res.vel;
	return out;
}

Dictionary LInterpolationSystem::update_non_continuous_float(float dt, float pos, float vel, float target_pos, float prev_target_pos)
{
	auto res = update_non_continues_data<float>(dt, {pos, vel}, target_pos, prev_target_pos);
	Dictionary out;
	out["pos"] = res.pos;
	out["vel"] = res.vel;
	return out;
}

Dictionary LInterpolationSystem::update_non_continuous_vector2(float dt, Vector2 pos, Vector2 vel, Vector2 target_pos, Vector2 prev_target_pos)
{
	auto res = update_non_continues_data<Vector2>(dt, {pos, vel}, target_pos, prev_target_pos);
	Dictionary out;
	out["pos"] = res.pos;
	out["vel"] = res.vel;
	return out;
}

Dictionary LInterpolationSystem::update_non_continuous_vector3(float dt, Vector3 pos, Vector3 vel, Vector3 target_pos, Vector3 prev_target_pos)
{
	auto res = update_non_continues_data<Vector3>(dt, {pos, vel}, target_pos, prev_target_pos);
	Dictionary out;
	out["pos"] = res.pos;
	out["vel"] = res.vel;
	return out;
}

// --- Modulo / Remainder Helpers (Degrees, matching original) ---

float LInterpolationSystem::modulo_value(float value) const
{
	return std::fmod(value, 360.0f);
}

Vector2 LInterpolationSystem::modulo_value(Vector2 value) const
{
	return Vector2(std::fmod(value.x, 360.0f), std::fmod(value.y, 360.0f));
}

Vector3 LInterpolationSystem::modulo_value(Vector3 value) const
{
	return Vector3(std::fmod(value.x, 360.0f), std::fmod(value.y, 360.0f), std::fmod(value.z, 360.0f));
}

float LInterpolationSystem::remainder_value(float value) const
{
	return std::remainderf(value, 360.0f);
}

Vector2 LInterpolationSystem::remainder_value(Vector2 value) const
{
	return Vector2(std::remainderf(value.x, 360.0f), std::remainderf(value.y, 360.0f));
}

Vector3 LInterpolationSystem::remainder_value(Vector3 value) const
{
	return Vector3(std::remainderf(value.x, 360.0f), std::remainderf(value.y, 360.0f), std::remainderf(value.z, 360.0f));
}

// --- Godot Bindings ---

void LInterpolationSystem::_bind_methods()
{
	using namespace godot;

	ClassDB::bind_method(D_METHOD("set_parameters", "frequency", "damping", "initial_response"), &LInterpolationSystem::set_parameters);
	ClassDB::bind_method(D_METHOD("update_system", "dt"), &LInterpolationSystem::update_system);

	ClassDB::bind_method(
			D_METHOD("update_continuous_float", "dt", "pos", "vel", "target_pos", "prev_target_pos"), &LInterpolationSystem::update_continuous_float
	);
	ClassDB::bind_method(
			D_METHOD("update_continuous_vector2", "dt", "pos", "vel", "target_pos", "prev_target_pos"),
			&LInterpolationSystem::update_continuous_vector2
	);
	ClassDB::bind_method(
			D_METHOD("update_continuous_vector3", "dt", "pos", "vel", "target_pos", "prev_target_pos"),
			&LInterpolationSystem::update_continuous_vector3
	);

	ClassDB::bind_method(
			D_METHOD("update_non_continuous_float", "dt", "pos", "vel", "target_pos", "prev_target_pos"),
			&LInterpolationSystem::update_non_continuous_float
	);
	ClassDB::bind_method(
			D_METHOD("update_non_continuous_vector2", "dt", "pos", "vel", "target_pos", "prev_target_pos"),
			&LInterpolationSystem::update_non_continuous_vector2
	);
	ClassDB::bind_method(
			D_METHOD("update_non_continuous_vector3", "dt", "pos", "vel", "target_pos", "prev_target_pos"),
			&LInterpolationSystem::update_non_continuous_vector3
	);
}
