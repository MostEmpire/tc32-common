/*
 * sdk_list.h -- the SDK's singly linked list.
 *
 * Restates the declarations of proj/common/list.h, whose functions are
 * defined in the SDK's proj/common/list.c.
 *
 * A list is the address of its head pointer. LIST(name) in the SDK declares
 * a static void * head plus a static list_t pointing at it, which is why a
 * unit that owns a list can pass the head's address as a constant.
 *
 * listLength returns a signed int, as defined: callers such as
 * mac_indirect_data.c compare it as signed against the queue size.
 */

/*
 * Copyright (c) 2021, Telink Semiconductor (Shanghai) Co., Ltd. ("TELINK")
 *   (the Telink Zigbee SDK's proj/common/list.h, whose declarations this file
 *   restates)
 * Copyright (C) 2026 The tc32-common authors.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#ifndef SDK_LIST_H
#define SDK_LIST_H

typedef void **list_t;

void *listHead(list_t list);
void  listAdd(list_t list, void *item);
void  listRemove(list_t list, void *item);
int   listLength(list_t list);

#endif /* SDK_LIST_H */
