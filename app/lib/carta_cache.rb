
class CartaCache
  EXPIRES_IN = 10.minutes

  def self.memory_cache
    @memory_cache ||= ActiveSupport::Cache::MemoryStore.new
  end

  # No ejecuta la query. list.model.merge(list) limpia relations de asociación para poder serializarlas en caché.
  def self.store(list, list_id)
    memory_cache.write(list_id, list.model.merge(list), expires_in: EXPIRES_IN, unless_exist: true)
  end

  def self.fetch(list_id, id)
    records = memory_cache.read(list_id)
    return nil unless records

    if !records.is_a?(Hash) # Comprobamos si se ha ejecutado la consulta o no, index_by la lanza
      records = records.index_by(&:id)
      memory_cache.write(list_id, records, expires_in: EXPIRES_IN)
    end

    records[id]
  end
end
