.pragma library

// A group exists only while it has live members in this QML engine.
const groups = [];

function update(item) {
    leave(item);
    if (!item.enabled || !item.key)
        return;
    let group = groups.find(g => g.key === item.key && g.scope === item.scope);
    if (!group) {
        group = {key: item.key, scope: item.scope, items: []};
        groups.push(group);
    }
    group.items.push(item);
    publish(group);
}

function leave(item) {
    const group = groups.find(g => g.items.includes(item));
    if (!group)
        return;
    group.items.splice(group.items.indexOf(item), 1);
    item.members = [];
    if (group.items.length)
        publish(group);
    else
        groups.splice(groups.indexOf(group), 1);
}

function publish(group) {
    const members = group.items.map(item => item.member);
    for (const item of group.items)
        item.members = members;
}
