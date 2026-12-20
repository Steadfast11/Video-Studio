// Gold sheet as ONE continuous surface (particle grid, position-based dynamics).
// Each cut-out piece is kept rigid by shape matching; across the cut lines only
// distance constraints remain, so the sheet folds exactly at the cuts.
// Few cuts -> a stiff plate; many cuts -> drapes like cloth.
import * as THREE from 'three';

export class Sheet {
  constructor({ size, cols, rows, perPiece = 64, origin, rot }) {
    // particles per piece side so the whole sheet has about `perPiece` particles across
    const px = Math.max(2, Math.round(perPiece / cols)), pz = Math.max(2, Math.round(perPiece / rows));
    this.nx = cols * px; this.nz = rows * pz;
    this.cols = cols; this.rows = rows; this.px = px; this.pz = pz;
    const N = this.nx * this.nz;
    this.N = N;
    this.x = new Float32Array(N * 3); this.p = new Float32Array(N * 3); this.v = new Float32Array(N * 3);
    this.rest = new Float32Array(N * 3);
    this.contact = new Uint8Array(N);
    const dx = size / (this.nx - 1), dz = size / (this.nz - 1);
    this.dx = dx; this.dz = dz;
    const tmp = new THREE.Vector3();
    for (let j = 0; j < this.nz; j++) for (let i = 0; i < this.nx; i++) {
      const k = j * this.nx + i;
      const lx = -size / 2 + i * dx, lz = -size / 2 + j * dz;
      this.rest[3 * k] = lx; this.rest[3 * k + 1] = 0; this.rest[3 * k + 2] = lz;
      tmp.set(lx, 0, lz).applyQuaternion(rot).add(origin);
      this.x[3 * k] = tmp.x; this.x[3 * k + 1] = tmp.y; this.x[3 * k + 2] = tmp.z;
    }
    this.p.set(this.x);
    // clusters = pieces
    this.clusters = [];
    for (let cj = 0; cj < rows; cj++) for (let ci = 0; ci < cols; ci++) {
      const idx = [];
      for (let j = cj * pz; j < (cj + 1) * pz; j++) for (let i = ci * px; i < (ci + 1) * px; i++) idx.push(j * this.nx + i);
      const c0 = [0, 0, 0];
      for (const k of idx) for (let a = 0; a < 3; a++) c0[a] += this.rest[3 * k + a] / idx.length;
      const r = new Float32Array(idx.length * 3);
      idx.forEach((k, n) => { for (let a = 0; a < 3; a++) r[3 * n + a] = this.rest[3 * k + a] - c0[a]; });
      this.clusters.push({ idx: Int32Array.from(idx), r, q: rot.clone(), c: new THREE.Vector3(), vprev: new THREE.Vector3(), cool: 0 });
    }
    // links across cuts (structural + shear) — the only thing holding neighbouring pieces together
    const links = [];
    const add = (a, b) => {
      const d = Math.hypot(this.rest[3 * a] - this.rest[3 * b], this.rest[3 * a + 2] - this.rest[3 * b + 2]);
      links.push(a, b); this._ld = this._ld || []; this._ld.push(d);
    };
    for (let j = 0; j < this.nz; j++) for (let i = 0; i < this.nx; i++) {
      const k = j * this.nx + i;
      if (i + 1 < this.nx && (i + 1) % px === 0) { add(k, k + 1); if (j + 1 < this.nz) add(k, k + this.nx + 1); if (j > 0) add(k, k - this.nx + 1); }
      if (j + 1 < this.nz && (j + 1) % pz === 0) { add(k, k + this.nx); }
    }
    // bending springs across the cuts (pairs two apart that straddle a cut): flat rest shape -> springy wobble
    const bends = [], blen = [];
    for (let j = 0; j < this.nz; j++) for (let i = 0; i < this.nx; i++) {
      const k = j * this.nx + i;
      if (i + 2 < this.nx && (((i + 1) % px === 0) || ((i + 2) % px === 0))) { bends.push(k, k + 2); blen.push(2 * dx); }
      if (j + 2 < this.nz && (((j + 1) % pz === 0) || ((j + 2) % pz === 0))) { bends.push(k, k + 2 * this.nx); blen.push(2 * dz); }
    }
    this.bends = Int32Array.from(bends); this.bendLen = Float32Array.from(blen);
    this.nrm = new Float32Array(N * 3);
    this.links = Int32Array.from(links); this.linkLen = Float32Array.from(this._ld || []);
  }

  shapeMatch(stiff) {
    const x = this.x, m = new THREE.Matrix3(), R = new THREE.Matrix4();
    const col = [new THREE.Vector3(), new THREE.Vector3(), new THREE.Vector3()];
    const rc = [new THREE.Vector3(), new THREE.Vector3(), new THREE.Vector3()];
    const omega = new THREE.Vector3(), t = new THREE.Vector3(), dq = new THREE.Quaternion();
    for (const C of this.clusters) {
      const idx = C.idx, n = idx.length, r = C.r;
      let cx = 0, cy = 0, cz = 0;
      for (let a = 0; a < n; a++) { const k = idx[a]; cx += x[3 * k]; cy += x[3 * k + 1]; cz += x[3 * k + 2]; }
      cx /= n; cy /= n; cz /= n; C.c.set(cx, cy, cz);
      // A = sum (x - c) r^T, stored by columns
      let a00 = 0, a01 = 0, a02 = 0, a10 = 0, a11 = 0, a12 = 0, a20 = 0, a21 = 0, a22 = 0;
      for (let a = 0; a < n; a++) {
        const k = idx[a], qx = x[3 * k] - cx, qy = x[3 * k + 1] - cy, qz = x[3 * k + 2] - cz;
        const rx = r[3 * a], ry = r[3 * a + 1], rz = r[3 * a + 2];
        a00 += qx * rx; a01 += qx * ry; a02 += qx * rz;
        a10 += qy * rx; a11 += qy * ry; a12 += qy * rz;
        a20 += qz * rx; a21 += qz * ry; a22 += qz * rz;
      }
      col[0].set(a00, a10, a20); col[1].set(a01, a11, a21); col[2].set(a02, a12, a22);
      // rotation extraction (Müller et al. 2016), warm-started
      for (let it = 0; it < 4; it++) {
        R.makeRotationFromQuaternion(C.q);
        rc[0].setFromMatrixColumn(R, 0); rc[1].setFromMatrixColumn(R, 1); rc[2].setFromMatrixColumn(R, 2);
        omega.set(0, 0, 0);
        let den = 0;
        for (let c = 0; c < 3; c++) { omega.add(t.crossVectors(rc[c], col[c])); den += rc[c].dot(col[c]); }
        omega.multiplyScalar(1 / (Math.abs(den) + 1e-9));
        const w = omega.length();
        if (w < 1e-9) break;
        dq.setFromAxisAngle(omega.divideScalar(w), w);
        C.q.premultiply(dq).normalize();
      }
      R.makeRotationFromQuaternion(C.q);
      const e = R.elements;
      for (let a = 0; a < n; a++) {
        const k = idx[a], rx = r[3 * a], ry = r[3 * a + 1], rz = r[3 * a + 2];
        const gx = cx + e[0] * rx + e[4] * ry + e[8] * rz;
        const gy = cy + e[1] * rx + e[5] * ry + e[9] * rz;
        const gz = cz + e[2] * rx + e[6] * ry + e[10] * rz;
        x[3 * k] += (gx - x[3 * k]) * stiff; x[3 * k + 1] += (gy - x[3 * k + 1]) * stiff; x[3 * k + 2] += (gz - x[3 * k + 2]) * stiff;
      }
    }
  }

  solveLinks(stiff = 1, L = this.links, len = this.linkLen) {
    const x = this.x;
    for (let l = 0; l < len.length; l++) {
      const a = L[2 * l], b = L[2 * l + 1];
      const dx = x[3 * b] - x[3 * a], dy = x[3 * b + 1] - x[3 * a + 1], dz = x[3 * b + 2] - x[3 * a + 2];
      const d = Math.sqrt(dx * dx + dy * dy + dz * dz) + 1e-9;
      const s = 0.5 * stiff * (d - len[l]) / d;
      x[3 * a] += dx * s; x[3 * a + 1] += dy * s; x[3 * a + 2] += dz * s;
      x[3 * b] -= dx * s; x[3 * b + 1] -= dy * s; x[3 * b + 2] -= dz * s;
    }
  }

  step(dt, g, collide, friction, jelly = 0, rigid = 1) {
    const { x, p, v, N } = this;
    for (let k = 0; k < N; k++) {
      v[3 * k + 1] -= g * dt;
      p[3 * k] = x[3 * k]; p[3 * k + 1] = x[3 * k + 1]; p[3 * k + 2] = x[3 * k + 2];
      x[3 * k] += v[3 * k] * dt; x[3 * k + 1] += v[3 * k + 1] * dt; x[3 * k + 2] += v[3 * k + 2] * dt;
    }
    // jelly: soft, springy links (stretch and wobble back) instead of rigid ones
    if (jelly > 0) this.solveLinks(0.06 * jelly, this.bends, this.bendLen);
    this.solveLinks(1);
    this.shapeMatch(rigid);
    this.solveLinks(1);
    let hit = false;
    for (let k = 0; k < N; k++) {
      this.contact[k] = 0;
      const nrm = collide(x, k);
      if (nrm) {
        this.contact[k] = 1; hit = true;
        this.nrm[3 * k] = nrm[0]; this.nrm[3 * k + 1] = nrm[1]; this.nrm[3 * k + 2] = nrm[2];
        // friction: remove part of the tangential move of this substep
        const mx = x[3 * k] - p[3 * k], my = x[3 * k + 1] - p[3 * k + 1], mz = x[3 * k + 2] - p[3 * k + 2];
        const mn = mx * nrm[0] + my * nrm[1] + mz * nrm[2];
        const tx = mx - mn * nrm[0], ty = my - mn * nrm[1], tz = mz - mn * nrm[2];
        x[3 * k] -= tx * friction; x[3 * k + 1] -= ty * friction; x[3 * k + 2] -= tz * friction;
      }
    }
    const damp = 0.999 + 0.0008 * jelly;
    for (let k = 0; k < 3 * N; k++) v[k] = (x[k] - p[k]) / dt * damp;
    if (jelly > 0) {   // jelly bounces a little off what it hits
      const e = 0.35 * jelly;
      for (let k = 0; k < N; k++) if (this.contact[k]) {
        const nx = this.nrm[3 * k], ny = this.nrm[3 * k + 1], nz = this.nrm[3 * k + 2];
        const pv = (x[3 * k] - p[3 * k]) * nx + (x[3 * k + 1] - p[3 * k + 1]) * ny + (x[3 * k + 2] - p[3 * k + 2]) * nz;
        const vin = -Math.min(0, (v[3 * k] * nx + v[3 * k + 1] * ny + v[3 * k + 2] * nz));
        if (pv > 0) { v[3 * k] += nx * e * pv / dt; v[3 * k + 1] += ny * e * pv / dt; v[3 * k + 2] += nz * e * pv / dt; }
      }
    }
    return hit;
  }
}
