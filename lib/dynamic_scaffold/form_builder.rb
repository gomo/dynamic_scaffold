# frozen_string_literal: true

module DynamicScaffold
  class FormBuilder
    # A presentation-only container; its items keep the original form scope.
    class Group
      attr_reader :legend, :items

      def initialize(legend, &item_builder)
        @legend = legend
        @item_builder = item_builder
        @items = []
      end

      def item(type, *args, &block)
        item = @item_builder.call(type, *args, &block)
        @items << item
        item
      end
    end

    attr_accessor :parent_item

    def initialize(config)
      @config = config
      @items = []
      @elements = []
      @permit_params = []
    end

    def items
      if @elements.empty?
        @config.model.column_names.each do |column|
          type = :text_field
          type = :hidden_field if @config.scope&.include?(column.to_sym)
          item = Form::Item::SingleOption.new(@config, type, column)
          item.parent_item = parent_item
          @items << item
          @elements << item
        end
      end
      @items
    end

    # Rendering order, including group boundaries. Other consumers use items.
    def elements
      items
      @elements
    end

    def group(legend)
      group = Group.new(legend) { |type, *args, &block| build_item(type, *args, &block) }
      @elements << group
      yield group
      group
    end

    def permit_params(*params)
      if params.empty?
        @permit_params
      else
        @permit_params.concat(params)
        self
      end
    end

    def item(type, *args, &block)
      item = build_item(type, *args, &block)
      @elements << item
      item
    end

    private

    def build_item(type, *args, &block)
      item = Form::Item::Base.create(@config, type, *args, &block)
      item.parent_item = parent_item
      @items << item
      item
    end
  end
end
