.pragma library

// Subtract each window from the remaining visible pieces, including tiled windows.
function covered(bounds, windows) {
    if (bounds.width <= 0 || bounds.height <= 0)
        return false;
    let visible = [bounds];
    for (const w of windows) {
        const next = [];
        for (const r of visible) {
            const left = Math.max(r.x, w.x);
            const top = Math.max(r.y, w.y);
            const right = Math.min(r.x + r.width, w.x + w.width);
            const bottom = Math.min(r.y + r.height, w.y + w.height);
            if (right <= left || bottom <= top) {
                next.push(r);
                continue;
            }
            if (left > r.x)
                next.push(Qt.rect(r.x, r.y, left - r.x, r.height));
            if (right < r.x + r.width)
                next.push(Qt.rect(right, r.y, r.x + r.width - right, r.height));
            if (top > r.y)
                next.push(Qt.rect(left, r.y, right - left, top - r.y));
            if (bottom < r.y + r.height)
                next.push(Qt.rect(left, bottom, right - left, r.y + r.height - bottom));
        }
        if (!next.length)
            return true;
        visible = next;
    }
    return false;
}
