# frozen_string_literal: true

require 'rails_helper'

RSpec.describe DynamicScaffold::FormBuilder do
  let(:config) { DynamicScaffold::Config.new(Country, nil) }
  let(:form) { config.form }

  it 'enumerates grouped and ordinary items as the same flat objects' do
    first = form.item(:text_field, :id)
    grouped = nil
    group = form.group('Details') do |fields|
      grouped = fields.item(:text_field, :name).label('Country name').note { 'Note' }
    end
    last = form.item(:text_field, :sequence)

    expect(form.items).to eq [first, grouped, last]
    expect(form.elements).to eq [first, group, last]
    expect(group).to be_a(DynamicScaffold::Form::Group)
    expect(group.items).to eq [grouped]
    expect(grouped.label).to eq 'Country name'
    expect(grouped.notes?).to be true
    expect(grouped.parent_item).to be_nil
  end

  it 'forwards custom item blocks and preserves the parent item' do
    form.parent_item = double('parent item')
    item = nil
    form.group('Custom') do |group|
      item = group.item(:block, :custom) { |_builder, _field| 'Custom content' }
    end

    expect(item.parent_item).to eq form.parent_item
    expect(item.render(nil, nil)).to eq 'Custom content'
  end

  it 'configures legend attributes without replacing its text and supports chaining' do
    group = form.group('Details') { |_fields| }

    expect(group.legend(class: 'custom-legend')).to equal(group)
    expect(group.legend).to eq 'Details'
    expect(group.legend('Updated details', class: 'updated-legend')).to equal(group)
    expect(group.legend).to eq 'Updated details'
  end

  it 'uses default columns for both enumeration and rendering when unconfigured' do
    expect(form.elements).to eq form.items
    expect(form.items.map(&:name)).to eq Country.column_names
  end

  it 'does not populate an empty group with default model columns' do
    group = form.group('Empty') { |_fields| }

    expect(form.items).to be_empty
    expect(form.elements).to eq [group]
    expect(group.items).to be_empty
  end
end
