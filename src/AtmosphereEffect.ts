import { BlendFunction, Effect, EffectAttribute } from "postprocessing";
import { Light, Matrix4, Mesh, PerspectiveCamera, Uniform, Vector3 } from "three";

import shader from "./atmosphere.glsl";

type MyUniform = Uniform<Vector3 | Matrix4 | number>;

export default class AtmosphereEffect extends Effect {

    constructor(
        private camera: PerspectiveCamera,
        private sphere: Mesh,
        private radius: number,
        private sun: Light,
    ) {
        console.log(shader);
        super("Atmosphere", shader, {
            blendFunction: BlendFunction.NORMAL,
            attributes: EffectAttribute.DEPTH,
            uniforms: new Map<string, MyUniform>([
                ["camera", new Uniform(camera.position)],
                ["invProjection", new Uniform(camera.projectionMatrixInverse)],
                ["invView", new Uniform(camera.matrixWorld)],
                ["sunPos", new Uniform(sun.position)],
                ["planetPos", new Uniform(sphere.position)],
                ["surface", new Uniform(radius)],
                ["scaleHeightRlh", new Uniform(1.2)],
                ["scaleHeightMie", new Uniform(0.8)],
                ["density0", new Uniform(0.7)],
            ]),
        });
    }


}