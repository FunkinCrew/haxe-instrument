package instrument.profiler.reporter.data;

typedef D3FlameNode =
{
  var name:String;
  var value:Float;
  @:optional
  var children:Array<D3FlameNode>;
}
