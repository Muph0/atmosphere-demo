declare module "*.glsl" {
  const source: string; // matches esbuild --loader:.glsl=text (or dataurl/file => string)
  export default source;
}
