package issues.testcases;

class VariableNames
{
  static var instrument:String = "guitar";

  static function main()
  {
    trace(play(instrument));
  }

  static function play(instrument:String):Int
  {
    return instrument == "guitar" ? 1 : 2;
  }
}
