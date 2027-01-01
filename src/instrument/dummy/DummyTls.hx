package instrument.dummy;

@:ignoreInstrument
class DummyTls<T>
{
  public var value:Null<T>;

  public function new()
  {
    value = null;
  }
}
