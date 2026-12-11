import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ====================== ДАННЫЕ ======================
class MapDef {
  final String name, emoji;
  final Color color;
  final List<String> stations;
  const MapDef(this.name, this.emoji, this.color, this.stations);
}

const maps = <MapDef>[
  MapDef('Ананасовая ферма', '🌴', Color(0xFF7CB342), [
    'Грядка', 'Лейка', 'Компост', 'Теплица', 'Скворечник', 'Колодец', 'Пугало',
    'Мельница', 'Трактор', 'Пасека', 'Амбар', 'Оранжерея', 'Рынок', 'Погреб', 'Агрокомбинат'
  ]),
  MapDef('Солнечный пляж', '🏖️', Color(0xFF29B6F6), [
    'Шезлонг', 'Зонтик', 'Ларёк с соком', 'Сёрф-школа', 'Пирс', 'Маяк', 'Яхта',
    'Бар на пляже', 'Дайвинг-центр', 'Отель', 'Аквапарк', 'Порт', 'Казино
