import { Vector3 } from "three";

export const enum Controls {
    Up, Down, Left, Right, Forward, Backward, Sprint
}

export class KeyState {
    private keyState: Set<string> = new Set();
    private listeners: ((this: Document, e: KeyboardEvent) => void)[];
    preupdate?: () => void;

    constructor(private doc: Document) {
        const downListener = (e: KeyboardEvent) => this.onKey(e, true);
        const upListener = (e: KeyboardEvent) => this.onKey(e, false);

        doc.addEventListener('keydown', downListener);
        doc.addEventListener('keyup', upListener);
        this.listeners = [downListener, upListener];
    }

    unhook() {
        this.doc.removeEventListener('keydown', this.listeners[0]!);
        this.doc.removeEventListener('keyup', this.listeners[1]!);
    }

    private onKey(e: KeyboardEvent, down: boolean): void {
        //console.log("Key event", performance.now());
        if (down) {
            this.keyState.add(e.code);
        } else {
            this.keyState.delete(e.code);
        }
        this.preupdate?.call(undefined);
    }

    isDown(ctr: Controls): boolean {
        switch (ctr) {
            case Controls.Forward:
                return this.keyState.has('KeyW') || this.keyState.has('ArrowUp');
            case Controls.Backward:
                return this.keyState.has('KeyS') || this.keyState.has('ArrowDown');
            case Controls.Left:
                return this.keyState.has('KeyA') || this.keyState.has('ArrowLeft');
            case Controls.Right:
                return this.keyState.has('KeyD') || this.keyState.has('ArrowRight');
            case Controls.Up:
                return this.keyState.has('Space');
            case Controls.Down:
                return this.keyState.has('KeyC');
            case Controls.Sprint:
                return this.keyState.has('Shift');
        }
    }

    getControlVector(): Vector3 {
        const vec = new Vector3();
        if (this.isDown(Controls.Left)) vec.x -= 1;
        if (this.isDown(Controls.Right)) vec.x += 1;
        if (this.isDown(Controls.Up)) vec.y += 1;
        if (this.isDown(Controls.Down)) vec.y -= 1;
        if (this.isDown(Controls.Forward)) vec.z -= 1;
        if (this.isDown(Controls.Backward)) vec.z += 1;
        //if (vec.lengthSq() > 0) console.log("Control input", performance.now());
        return vec;
    }
}