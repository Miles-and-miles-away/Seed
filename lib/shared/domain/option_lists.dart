import 'package:seed_app/core/constants/app_constants.dart';

/// Whether [option] indexes one of the comparison columns.
bool isValidOption(int option) => option >= 0 && option < optionCount;

/// [state] with [option]'s list replaced by an unmodifiable copy of
/// [items]; the other columns are carried over untouched.
List<List<T>> withOption<T>(List<List<T>> state, int option, List<T> items) =>
    List.unmodifiable([
      for (var i = 0; i < optionCount; i++)
        if (i == option) List<T>.unmodifiable(items) else state[i],
    ]);

/// Both comparison columns, empty.
List<List<T>> emptyOptions<T>() =>
    List.unmodifiable([for (var i = 0; i < optionCount; i++) List<T>.empty()]);

/// [state] with [item] appended to [option]; unchanged for a bad option.
List<List<T>> withAdded<T>(List<List<T>> state, int option, T item) =>
    isValidOption(option)
    ? withOption(state, option, [...state[option], item])
    : state;

/// [state] with [item] at [index] of [option]; unchanged for a bad position.
List<List<T>> withUpdated<T>(
  List<List<T>> state,
  int option,
  int index,
  T item,
) => _hasItem(state, option, index)
    ? withOption(state, option, [...state[option]]..[index] = item)
    : state;

/// [state] without [index] of [option]; unchanged for a bad position.
List<List<T>> withRemoved<T>(List<List<T>> state, int option, int index) =>
    _hasItem(state, option, index)
    ? withOption(state, option, [...state[option]]..removeAt(index))
    : state;

bool _hasItem<T>(List<List<T>> state, int option, int index) =>
    isValidOption(option) && index >= 0 && index < state[option].length;
