package issues.testcases;

using issues.testcases.MacroTools;

class StringInterpolation
{
  static function main()
  {
    trace(describe(1), describe(5));
    trace('$$ ${[for (value in 0...3) if (value != 1) value]} ${[1, 2].map(value -> value > 1)}\n');
    trace('nested ${describe(2) == "small" ? 'yes ${2 > 1}' : "no"}', "no ${1 > 2} interpolation", 'nor here: $ {1 > 2}');
    trace('${null ?? "default"}', '${1 > 2 ? 1 : 2}' + 3);
    trace(MacroTools.print('${1 > 2}'));
    var target:Dynamic = {name: "target", greet: null};
    target.greet = (text:String) -> text + "!";
    trace(target.greet('${1 < 2}'));
  }

  static function describe(value:Int):String
  {
    return '${value > 3 ? "large" : "small"}';
  }

  static function unused(value:Int):String
  {
    return 'always ${value > 3 ? "large" : "small"}';
  }
}
