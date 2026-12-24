extends Node
## Generates islands over and over for ~45 s to catch threading faults in world generation.

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	var n := 0
	while Time.get_ticks_msec() - t0 < 45000:
		var d := WorldData.new()
		d.setup(n * 17 + OS.get_process_id())
		d.build_heights()
		for pass_ in 2:
			var res := []
			res.resize(WorldData.CHUNKS * WorldData.CHUNKS)
			var job := d.build_chunk.bind(res) if pass_ == 0 else d.scatter_chunk.bind(res)
			var tid := WorkerThreadPool.add_group_task(job, res.size(), -1, true)
			while not WorkerThreadPool.is_group_task_completed(tid): await get_tree().process_frame
			WorkerThreadPool.wait_for_group_task_completion(tid)
			if pass_ == 0: d.finish_maps(res)
			for r: Variant in res:
				if r == null: print("MISSING chunk")
		n += 1
	print("generated ", n)
	get_tree().quit()
