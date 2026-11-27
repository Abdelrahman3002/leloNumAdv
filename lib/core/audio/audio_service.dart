import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';

class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  AudioPlayer? _bgmPlayer;
  AudioPlayer? _sfxPlayer;

  static const _prefsMusicKey = 'audio_music_enabled';
  static const _prefsSfxKey = 'audio_sfx_enabled';
  static const _prefsMusicVolumeKey = 'audio_music_volume';
  static const _prefsSfxVolumeKey = 'audio_sfx_volume';

  bool _musicEnabled = true;
  bool _sfxEnabled = true;
  double _musicVolume = 0.5;
  double _sfxVolume = 0.7;
  bool _awaitingUserInteraction = false;

  bool get musicEnabled => _musicEnabled;
  bool get sfxEnabled => _sfxEnabled;
  double get musicVolume => _musicVolume;
  double get sfxVolume => _sfxVolume;

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _musicEnabled = prefs.getBool(_prefsMusicKey) ?? true;
      _sfxEnabled = prefs.getBool(_prefsSfxKey) ?? true;
      _musicVolume = prefs.getDouble(_prefsMusicVolumeKey) ?? 0.5;
      _sfxVolume = prefs.getDouble(_prefsSfxVolumeKey) ?? 0.7;
    } catch (_) {
      // SharedPreferences may fail on some platforms; use defaults.
    }

    if (_musicEnabled) {
      unawaited(_startBackgroundMusic());
    }
  }

  Future<void> _startBackgroundMusic() async {
    try {
      _bgmPlayer?.dispose();
      _bgmPlayer = AudioPlayer();
      await _bgmPlayer!.setReleaseMode(ReleaseMode.loop);
      await _bgmPlayer!.setVolume(_musicVolume);
      await _bgmPlayer!.play(AssetSource('sounds/Bacground.mp3'));
      _awaitingUserInteraction = false;
    } catch (e) {
      if (kIsWeb) {
        _awaitingUserInteraction = true;
      }
      // BGM is non-critical; fail silently.
    }
  }

  /// Call on any user interaction (button tap, etc.) to unblock web audio.
  Future<void> ensureUnblocked() async {
    if (!_awaitingUserInteraction) return;
    _awaitingUserInteraction = false;
    if (_musicEnabled) {
      await _startBackgroundMusic();
    }
  }

  Future<void> toggleMusic() async {
    _musicEnabled = !_musicEnabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefsMusicKey, _musicEnabled);
    } catch (_) {}

    if (_musicEnabled) {
      await _startBackgroundMusic();
    } else {
      await _bgmPlayer?.stop();
      await _bgmPlayer?.dispose();
      _bgmPlayer = null;
    }
  }

  Future<void> toggleSfx() async {
    _sfxEnabled = !_sfxEnabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefsSfxKey, _sfxEnabled);
    } catch (_) {}
  }

  Future<void> setMusicVolume(double volume) async {
    _musicVolume = volume.clamp(0.0, 1.0);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_prefsMusicVolumeKey, _musicVolume);
    } catch (_) {}
    await _bgmPlayer?.setVolume(_musicVolume);
  }

  Future<void> setSfxVolume(double volume) async {
    _sfxVolume = volume.clamp(0.0, 1.0);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_prefsSfxVolumeKey, _sfxVolume);
    } catch (_) {}
  }

  Future<void> playSfx(String assetName) async {
    if (!_sfxEnabled) return;
    try {
      _sfxPlayer ??= AudioPlayer();
      await _sfxPlayer!.setVolume(_sfxVolume);
      await _sfxPlayer!.stop();
      await _sfxPlayer!.play(AssetSource('sounds/$assetName'));
    } catch (_) {
      // SFX is non-critical
    }
  }

  /// Play the spoken number audio stored under assets/audios/<number>.mp3
  /// (files are named 0, 1, 2, ... with the .mp3 extension).
  Future<void> playNumberAudio(int number) async {
    if (!_sfxEnabled) return;
    try {
      _sfxPlayer ??= AudioPlayer();
      await _sfxPlayer!.setVolume(_sfxVolume);
      await _sfxPlayer!.stop();
      await _sfxPlayer!.play(AssetSource('audios/$number.mp3'));
    } catch (_) {
      // SFX is non-critical
    }
  }

  Future<void> dispose() async {
    await _bgmPlayer?.dispose();
    await _sfxPlayer?.dispose();
    _bgmPlayer = null;
    _sfxPlayer = null;
  }
}