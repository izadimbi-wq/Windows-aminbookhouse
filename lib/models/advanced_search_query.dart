
enum SearchField {
  title,
  persianTitle,
  catalogId,
  author,
  translator,
  editor,
  publisher,
  publicationPlace,
  publicationYear,
  language,
  languageCode,
  subjects,
  keywords,
  textAttachment,
  audioAttachment,
}

enum SearchOperator {
  contains,
  equals,
  startsWith,
  endsWith,
  doesNotContain,
  isEmpty,
  isNotEmpty,
  greaterThan,
  greaterThanOrEqual,
  lessThan,
  lessThanOrEqual,
  between,
}

enum BooleanOperator {
  and,
  or,
}

enum SearchValueType {
  text,
  number,
  range,
  none,
}

sealed class SearchExpression {
  const SearchExpression();
}

class SearchCondition extends SearchExpression {
  const SearchCondition({
    required this.field,
    required this.operator,
    this.value = '',
    this.secondValue,
  });

  final SearchField field;
  final SearchOperator operator;
  final String value;
  final String? secondValue;

  bool get isValid {
    if (operator == SearchOperator.isEmpty ||
        operator == SearchOperator.isNotEmpty) {
      return true;
    }

    if (value.trim().isEmpty) return false;

    if (operator == SearchOperator.between) {
      return secondValue != null &&
          secondValue!.trim().isNotEmpty;
    }

    return true;
  }

  SearchValueType get valueType {
    if (operator == SearchOperator.isEmpty ||
        operator == SearchOperator.isNotEmpty) {
      return SearchValueType.none;
    }

    if (operator == SearchOperator.between) {
      return SearchValueType.range;
    }

    if (field == SearchField.publicationYear) {
      return SearchValueType.number;
    }

    return SearchValueType.text;
  }
}

class SearchGroup extends SearchExpression {
  const SearchGroup({
    required this.expressions,
    this.operator = BooleanOperator.and,
    this.negated = false,
  });

  final List<SearchExpression> expressions;

  final BooleanOperator operator;

  final bool negated;

  bool get isValid {
    if (expressions.isEmpty) return false;

    return expressions.every((expression) {
      if (expression is SearchCondition) {
        return expression.isValid;
      }

      if (expression is SearchGroup) {
        return expression.isValid;
      }

      return false;
    });
  }
}

class AdvancedSearchQuery {
  const AdvancedSearchQuery({
    required this.root,
  });

  final SearchGroup root;

  bool get isValid => root.isValid;
}
