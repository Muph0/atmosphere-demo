import { BlendFunction, BloomEffect, EffectComposer, EffectPass, RenderPass } from "postprocessing";
import * as THREE from "three";
import { Vector3 } from "three";
import AtmosphereEffect from "./AtmosphereEffect";
import { Controls, KeyState } from "./keyboard";



(async () => {

    const canvas = document.getElementById("app") as HTMLCanvasElement;

    // Renderer
    const renderer = new THREE.WebGLRenderer({ canvas, antialias: false, logarithmicDepthBuffer: false });
    renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
    renderer.setSize(window.innerWidth, window.innerHeight);

    // Scene & camera
    const scene = new THREE.Scene();
    scene.background = new THREE.Color(0x00000d);

    const ballRadius = 80;
    const camera = new THREE.PerspectiveCamera(
        90,
        window.innerWidth / window.innerHeight,
        0.02,
        10000
    );
    scene.add(camera);

    // Light
    const light = new THREE.DirectionalLight(0xffffff, 1);
    light.position.set(30000, 0, 10000);
    scene.add(light);

    const ball = new THREE.Mesh(
        new THREE.SphereGeometry(ballRadius, 128, 128),
        new THREE.MeshLambertMaterial({ color: 0x88dd00 }),
    );
    scene.add(ball);

    { // Position camera
        const camTheta = -0.05;
        const r = ballRadius + 0.05;
        camera.position.set(Math.sin(camTheta) * r, Math.cos(camTheta) * r, 0);
        camera.rotation.set(0, 0, 0, 'YXZ');
        camera.lookAt(light.position);
    }

    // Effects
    const composer = new EffectComposer(renderer, {
        frameBufferType: THREE.HalfFloatType,
    });
    const atmoEffect = new AtmosphereEffect(camera, ball, ballRadius, light);
    const bloomEffect = new BloomEffect({
        luminanceThreshold: 1,
        blendFunction: BlendFunction.ADD,
    });

    composer.addPass(new RenderPass(scene, camera));
    composer.addPass(new EffectPass(camera, atmoEffect));
    composer.addPass(new EffectPass(camera, bloomEffect));

    // Resize handling
    window.addEventListener("resize", () => {
        const w = window.innerWidth;
        const h = window.innerHeight;
        camera.aspect = w / h;
        camera.updateProjectionMatrix();
        composer.setSize(w, h);
    });

    canvas.addEventListener("click", () => {
        canvas.requestPointerLock();
    });

    document.addEventListener("pointerlockchange", () => {
        if (document.pointerLockElement === canvas) {
            document.addEventListener("mousemove", onMouseMove);
        } else {
            document.removeEventListener("mousemove", onMouseMove);
        }
    });

    function onMouseMove(e: MouseEvent) {
        const sensitivity = 0.002; // tweak to taste
        camera.rotation.y -= e.movementX * sensitivity;
        camera.rotation.x -= e.movementY * sensitivity;


        // clamp pitch so you can’t flip
        const maxPitch = Math.PI / 2 - 0.01;
        camera.rotation.x = Math.max(-maxPitch, Math.min(maxPitch, camera.rotation.x));
    }

    // Keyboard inputs
    const kbs = new KeyState(document);
    function updateInputs() {
        let ctrl = kbs.getControlVector();
        let speed = Math.max(1e-5, camera.position.distanceTo(ball.position) - ballRadius) * 0.03;
        if (kbs.isDown(Controls.Sprint)) {
            speed *= 10;
        }
        ctrl.normalize().multiplyScalar(speed);
        ctrl.applyEuler(camera.rotation);
        camera.position.add(ctrl);
    }

    // Loop
    function tick(t = 0) {
        updateInputs();
        camera.updateMatrix();

        composer.render(0.016);
        requestAnimationFrame(tick);
    }
    tick();

})();